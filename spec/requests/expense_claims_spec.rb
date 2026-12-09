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
    other_society.memberships.create!(user: officer, role: :officer)
    sign_in(officer)
    post society_expense_claim_approval_path(society, claim)
    expect(response).to have_http_status(:not_found)
  end

  it "requires authentication for claim writes" do
    post society_expense_claims_path(society), params: {
      expense_claim: { description: "Supplies", amount_cents: "100" }
    }
    expect(response).to redirect_to(new_session_path)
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
