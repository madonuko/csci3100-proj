require "rails_helper"

RSpec.describe "Expense claims", type: :request do
  let(:member) { create_user(email: "member@example.com", name: "Member") }
  let(:officer) { create_user(email: "officer@example.com", name: "Officer") }
  let(:society) { Society.create!(name: "Computer Society", remaining_budget_cents: 10_000) }
  let!(:member_membership) { society.memberships.create!(user: member, role: :member) }
  let!(:officer_membership) { society.memberships.create!(user: officer, role: :officer) }

  it "allows a member to submit and view a claim" do
    sign_in(member)

    expect do
      post society_expense_claims_path(society), params: {
        expense_claim: {
          description: "Conference supplies",
          amount_cents: "2500",
          receipts: [ fixture_file_upload("receipt.txt", "text/plain") ]
        }
      }
    end.to change(ExpenseClaim, :count).by(1)

    claim = ExpenseClaim.last
    expect(claim.submitter).to eq(member_membership)
    expect(claim).to be_submitted
    expect(claim.receipts).to be_attached
    expect(response).to redirect_to(society_expense_claim_path(society, claim))

    get society_expense_claim_path(society, claim)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Conference supplies")
  end

  it "allows officers to approve claims and deduct the budget once" do
    claim = build_claim
    sign_in(officer)

    post society_expense_claim_approval_path(society, claim)
    expect(response).to redirect_to(society_expense_claim_path(society, claim))
    expect(claim.reload).to be_approved
    expect(claim.reviewer).to eq(officer_membership)
    expect(society.reload.remaining_budget_cents).to eq(7_500)
  end

  it "allows officers to reject or request revisions" do
    sign_in(officer)
    revision_claim = build_claim
    reject_claim = build_claim(amount_cents: 1_000)

    post society_expense_claim_revision_request_path(society, revision_claim), params: { review_note: "Add a clearer receipt" }
    expect(revision_claim.reload).to be_revision_requested
    expect(revision_claim.review_note).to eq("Add a clearer receipt")

    post society_expense_claim_rejection_path(society, reject_claim), params: { review_note: "Incorrect purchase" }
    expect(reject_claim.reload).to be_rejected
    expect(reject_claim.review_note).to eq("Incorrect purchase")
  end

  it "lets only the submitter edit a revision and resubmit it" do
    claim = build_claim
    claim.request_revisions!(officer: officer_membership, note: "Clarify it")
    sign_in(member)

    get edit_society_expense_claim_path(society, claim)
    expect(response).to have_http_status(:ok)

    patch society_expense_claim_path(society, claim), params: {
      expense_claim: {
        description: "Clarified supplies",
        amount_cents: "3000",
        receipts: [ fixture_file_upload("receipt.txt", "text/plain") ]
      }
    }
    expect(claim.reload.description).to eq("Clarified supplies")
    expect(claim.amount_cents).to eq(3_000)
    expect(claim.receipts.count).to eq(2)

    post society_expense_claim_resubmission_path(society, claim)
    expect(claim.reload).to be_submitted
  end

  it "prevents editing a claim that is not awaiting revisions" do
    claim = build_claim
    sign_in(member)

    get edit_society_expense_claim_path(society, claim)
    expect(response).to redirect_to(society_expense_claim_path(society, claim))

    patch society_expense_claim_path(society, claim), params: {
      expense_claim: { description: "Edited too early", amount_cents: "3000" }
    }
    expect(response).to redirect_to(society_expense_claim_path(society, claim))
    expect(claim.reload.description).to eq("Event supplies")
  end

  it "allows submitting a replacement claim for a rejected claim" do
    original = build_claim
    original.reject!(officer: officer_membership, note: "Wrong category")
    sign_in(member)

    get new_society_expense_claim_path(society, original_claim_id: original.id)
    expect(response).to have_http_status(:ok)

    expect do
      post society_expense_claims_path(society), params: {
        expense_claim: {
          description: "Corrected supplies",
          amount_cents: "2500",
          original_claim_id: original.id,
          receipts: [ fixture_file_upload("receipt.txt", "text/plain") ]
        }
      }
    end.to change(ExpenseClaim, :count).by(1)

    expect(ExpenseClaim.last.original_claim).to eq(original)
  end

  it "prevents ordinary members and foreign officers from reviewing claims" do
    claim = build_claim
    sign_in(member)
    post society_expense_claim_approval_path(society, claim)
    expect(response).to have_http_status(:not_found)
    expect(claim.reload).to be_submitted

    other_society = Society.create!(name: "Other society")
    foreign_officer = create_user(email: "foreign@example.com", name: "Foreign officer")
    other_society.memberships.create!(user: foreign_officer, role: :officer)
    delete session_path
    sign_in(foreign_officer)
    post society_expense_claim_approval_path(society, claim)
    expect(response).to have_http_status(:not_found)
  end

  it "requires authentication for claim writes" do
    post society_expense_claims_path(society), params: {
      expense_claim: { description: "Supplies", amount_cents: "100" }
    }
    expect(response).to redirect_to(new_session_path)
  end

  it "filters the society's claims by status and submitter" do
    submitted = build_claim(description: "Pending member claim")
    approved = build_claim(description: "Approved member claim")
    approved.approve!(officer: officer_membership)
    officer_claim = build_claim(submitter: officer_membership, description: "Officer claim")
    sign_in(member)

    get society_expense_claims_path(society), params: { scope: "mine", status: "submitted" }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include(submitted.description)
    expect(response.body).not_to include(approved.description, officer_claim.description)

    get society_expense_claims_path(society), params: { status: "approved" }
    expect(response.body).to include(approved.description)
    expect(response.body).not_to include(submitted.description, officer_claim.description)

    get society_expense_claims_path(society), params: { status: "invalid" }
    expect(response).to have_http_status(:bad_request)
  end

  it "does not allow members to view a different society's claims" do
    foreign_society = Society.create!(name: "Foreign society")
    foreign_membership = foreign_society.memberships.create!(user: officer, role: :officer)
    foreign_claim = foreign_society.expense_claims.new(
      submitter: foreign_membership, description: "Foreign claim", amount_cents: 100
    )
    foreign_claim.receipts.attach(io: StringIO.new("Receipt"), filename: "receipt.txt")
    foreign_claim.save!
    sign_in(member)

    get society_expense_claims_path(foreign_society)
    expect(response).to have_http_status(:not_found)
    get society_expense_claim_path(foreign_society, foreign_claim)
    expect(response).to have_http_status(:not_found)
    get society_expense_claim_path(society, foreign_claim)
    expect(response).to have_http_status(:not_found)
  end

  it "ignores forged approval and submitter fields on submission" do
    sign_in(member)
    post society_expense_claims_path(society), params: {
      expense_claim: {
        description: "Supplies", amount_cents: "100",
        receipts: [ fixture_file_upload("receipt.txt", "text/plain") ],
        status: "approved", reviewer_id: officer_membership.id, submitter_id: officer_membership.id,
        society_id: 999
      }
    }
    claim = ExpenseClaim.last
    expect(claim).to be_submitted
    expect(claim.submitter).to eq(member_membership)
    expect(claim.society).to eq(society)
    expect(claim.reviewer).to be_nil
    expect(society.reload.remaining_budget_cents).to eq(10_000)
  end

  it "requires receipts and a positive integer amount before submitting" do
    sign_in(member)
    expect do
      post society_expense_claims_path(society), params: {
        expense_claim: { description: "", amount_cents: "1.5" }
      }
    end.not_to change(ExpenseClaim, :count)
    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("Please fix the following", "Receipts")
  end

  it "prevents officers from approving their own claims through a direct request" do
    claim = build_claim(submitter: officer_membership)
    sign_in(officer)
    post society_expense_claim_approval_path(society, claim)
    expect(response).to redirect_to(society_expense_claim_path(society, claim))
    expect(claim.reload).to be_submitted
    expect(society.reload.remaining_budget_cents).to eq(10_000)
    follow_redirect!
    expect(response.body).to include("Members cannot approve their own claims")
  end

  it "prevents over-budget approval without changing the claim or budget" do
    claim = build_claim(amount_cents: 10_001)
    sign_in(officer)
    post society_expense_claim_approval_path(society, claim)
    expect(claim.reload).to be_submitted
    expect(society.reload.remaining_budget_cents).to eq(10_000)
    follow_redirect!
    expect(response.body).to include("exceeds the society")
  end

  it "keeps approved claims immutable and deducts the budget only once" do
    claim = build_claim
    sign_in(officer)
    post society_expense_claim_approval_path(society, claim)
    post society_expense_claim_approval_path(society, claim)
    post society_expense_claim_rejection_path(society, claim)
    post society_expense_claim_revision_request_path(society, claim)
    expect(claim.reload).to be_approved
    expect(society.reload.remaining_budget_cents).to eq(7_500)

    delete session_path
    sign_in(member)
    patch society_expense_claim_path(society, claim), params: {
      expense_claim: {
        description: "Changed", amount_cents: "1", receipts: [ fixture_file_upload("receipt.txt", "text/plain") ]
      }
    }
    expect(response).to redirect_to(society_expense_claim_path(society, claim))
    expect(claim.reload.description).to eq("Event supplies")
    expect(claim.amount_cents).to eq(2_500)
    expect(claim.receipts.count).to eq(1)
  end

  it "prevents another member from editing or resubmitting a revision" do
    claim = build_claim
    claim.request_revisions!(officer: officer_membership)
    other_member = create_user(email: "other@example.com")
    society.memberships.create!(user: other_member)
    sign_in(other_member)
    get edit_society_expense_claim_path(society, claim)
    expect(response).to have_http_status(:not_found)
    patch society_expense_claim_path(society, claim), params: { expense_claim: { description: "Changed" } }
    expect(response).to have_http_status(:not_found)
    post society_expense_claim_resubmission_path(society, claim)
    expect(response).to have_http_status(:not_found)
    expect(claim.reload).to be_revision_requested
    expect(claim.description).to eq("Event supplies")
  end

  it "rejects stale revision forms without overwriting changes or adding receipts" do
    claim = build_claim
    claim.request_revisions!(officer: officer_membership)
    old_version = claim.lock_version
    claim.update!(description: "Updated in another tab")
    sign_in(member)
    patch society_expense_claim_path(society, claim), params: {
      expense_claim: {
        description: "Stale edit", amount_cents: "100", lock_version: old_version,
        receipts: [ fixture_file_upload("receipt.txt", "text/plain") ]
      }
    }
    expect(response).to have_http_status(:conflict)
    expect(response.body).to include("changed while you were editing", "Updated in another tab")
    expect(claim.reload.description).to eq("Updated in another tab")
    expect(claim.amount_cents).to eq(2_500)
    expect(claim.receipts.count).to eq(1)
  end

  it "only accepts replacement references to the submitter's rejected claims" do
    submitted_claim = build_claim
    other_claim = build_claim(submitter: officer_membership)
    other_claim.reject!(officer: officer_membership)
    sign_in(member)
    get new_society_expense_claim_path(society, original_claim_id: submitted_claim.id)
    expect(response).to have_http_status(:not_found)
    get new_society_expense_claim_path(society, original_claim_id: other_claim.id)
    expect(response).to have_http_status(:not_found)
    expect do
      post society_expense_claims_path(society), params: {
        expense_claim: {
          description: "Replacement", amount_cents: "100", original_claim_id: submitted_claim.id,
          receipts: [ fixture_file_upload("receipt.txt", "text/plain") ]
        }
      }
    end.not_to change(ExpenseClaim, :count)
    expect(response).to have_http_status(:unprocessable_content)
  end

  def build_claim(**attributes)
    claim = society.expense_claims.new(
      { submitter: member_membership, description: "Event supplies", amount_cents: 2_500 }.merge(attributes)
    )
    claim.receipts.attach(io: StringIO.new("Fictional receipt"), filename: "receipt.txt", content_type: "text/plain")
    claim.save!
    claim
  end
end
