require "rails_helper"

RSpec.describe ExpenseClaim, type: :model do
  let(:society) { Society.create!(name: "Computer Science Society", remaining_budget_cents: 10_000) }
  let(:member) do
    society.memberships.create!(user: User.create!(name: "Member", email: "member@example.com", password: "secure-password"))
  end
  let(:officer) do
    society.memberships.create!(
      user: User.create!(name: "Officer", email: "officer@example.com", password: "secure-password"), role: :officer
    )
  end
  let!(:claim) { build_claim.tap(&:save!) }

  it "requires positive integer amounts and receipts" do
    invalid_claim = society.expense_claims.new(submitter: member, description: "Supplies", amount_cents: 0)
    expect(invalid_claim).not_to be_valid
    expect(invalid_claim.errors[:amount_cents]).not_to be_empty
    expect(invalid_claim.errors[:receipts]).not_to be_empty
    invalid_claim.amount_cents = 1.5
    expect(invalid_claim).not_to be_valid
  end

  it "deducts the budget exactly once on approval" do
    stale_claim = described_class.find(claim.id)
    claim.approve!(officer: officer)
    expect(claim).to be_approved
    expect(claim.reviewer).to eq(officer)
    expect(claim.reviewed_at).not_to be_nil
    expect(society.reload.remaining_budget_cents).to eq(7_500)

    expect { stale_claim.approve!(officer: officer) }.to raise_error(ActiveRecord::RecordInvalid)
    expect(society.reload.remaining_budget_cents).to eq(7_500)
  end

  it "checks the current budget rather than a cached value before approval" do
    Society.find(society.id).update!(remaining_budget_cents: 2_000)
    expect(society.remaining_budget_cents).to eq(10_000)
    expect { claim.approve!(officer: officer) }.to raise_error(ActiveRecord::RecordInvalid)
    expect(claim.reload).to be_submitted
    expect(society.reload.remaining_budget_cents).to eq(2_000)
  end

  it "approves a claim equal to the remaining budget" do
    society.update!(remaining_budget_cents: claim.amount_cents)
    claim.approve!(officer: officer)
    expect(society.reload.remaining_budget_cents).to eq(0)
  end

  it "prevents a second claim from overspending the shared budget" do
    other_claim = build_claim(amount_cents: 8_000)
    other_claim.save!
    claim.approve!(officer: officer)
    expect { other_claim.approve!(officer: officer) }.to raise_error(ActiveRecord::RecordInvalid)
    expect(other_claim.reload).to be_submitted
    expect(society.reload.remaining_budget_cents).to eq(7_500)
  end

  it "prevents members and officers from another society from reviewing" do
    foreign_society = Society.create!(name: "Other society")
    foreign_officer = foreign_society.memberships.create!(user: officer.user, role: :officer)
    [ member, foreign_officer, nil ].each do |reviewer|
      expect { claim.approve!(officer: reviewer) }.to raise_error(ActiveRecord::RecordInvalid)
      expect { claim.reject!(officer: reviewer) }.to raise_error(ActiveRecord::RecordInvalid)
      expect { claim.request_revisions!(officer: reviewer) }.to raise_error(ActiveRecord::RecordInvalid)
    end
  end

  it "prevents revoked officers from reviewing through stale objects" do
    stale_officer = Membership.find(officer.id)
    member.update!(role: :officer)
    officer.update!(role: :member)
    expect { claim.approve!(officer: stale_officer) }.to raise_error(ActiveRecord::RecordInvalid)
  end

  it "prevents officers from approving their own claims" do
    member.update!(role: :officer)
    expect { claim.approve!(officer: member) }.to raise_error(ActiveRecord::RecordInvalid)
    expect(society.reload.remaining_budget_cents).to eq(10_000)
  end

  it "prevents approved claims from being edited deleted or reviewed again" do
    claim.approve!(officer: officer)
    expect(claim.update(description: "Changed", amount_cents: 1)).to be false
    claim.reload
    expect(claim.destroy).to be false
    expect { claim.reject!(officer: officer) }.to raise_error(ActiveRecord::RecordInvalid)
    expect { claim.request_revisions!(officer: officer) }.to raise_error(ActiveRecord::RecordInvalid)
    expect { claim.resubmit! }.to raise_error(ActiveRecord::RecordInvalid)
    expect(claim.reload.amount_cents).to eq(2_500)
  end

  it "prevents receipts from being attached to approved claims through the model" do
    claim.approve!(officer: officer)
    expect(claim.receipts.attach(io: StringIO.new("Another receipt"), filename: "another.txt")).to be_nil
    expect(claim.reload.receipts.count).to eq(1)
  end

  it "prevents stale instances from editing or deleting a claim after approval" do
    stale_claim = described_class.find(claim.id)
    claim.approve!(officer: officer)
    expect { stale_claim.update!(description: "Stale edit") }.to raise_error(ActiveRecord::StaleObjectError)
    expect { stale_claim.destroy! }.to raise_error(ActiveRecord::StaleObjectError)
    expect(claim.reload.description).to eq("Event supplies")
  end

  it "rolls back the budget deduction when claim validation fails" do
    claim.reload.receipts.purge
    expect { claim.approve!(officer: officer) }.to raise_error(ActiveRecord::RecordInvalid)
    expect(society.reload.remaining_budget_cents).to eq(10_000)
    expect(claim.reload).to be_submitted
  end

  it "allows members to edit and resubmit when revisions are requested" do
    claim.request_revisions!(officer: officer, note: "Clarify the purchase")
    expect(claim).to be_revision_requested
    expect(claim.review_note).to eq("Clarify the purchase")
    claim.update!(description: "Clarified supplies", amount_cents: 3_000)
    claim.resubmit!
    expect(claim).to be_submitted
    expect(claim.reviewer).to be_nil
    expect(claim.reviewed_at).to be_nil
    expect(claim.review_note).to be_nil
    claim.approve!(officer: officer)
    expect(society.reload.remaining_budget_cents).to eq(7_000)
  end

  it "copies rejected claims with an original reference" do
    claim.reject!(officer: officer, note: "Incorrect receipt")
    expect { claim.resubmit! }.to raise_error(ActiveRecord::RecordInvalid)
    replacement = claim.new_claim_from_rejection
    expect(replacement).to be_new_record
    expect(replacement).to be_submitted
    expect(replacement.original_claim).to eq(claim)
    expect(replacement.submitter).to eq(member)
    expect(replacement.receipts).not_to be_attached
    replacement.receipts.attach(io: StringIO.new("Corrected receipt"), filename: "corrected.txt")
    replacement.save!
    expect(claim.replacement_claims.to_a).to eq([ replacement ])
    expect(society.reload.remaining_budget_cents).to eq(10_000)
  end

  it "prevents claims from referencing another member's rejected claim" do
    claim.reject!(officer: officer)
    replacement = build_claim(submitter: officer)
    replacement.original_claim = claim
    expect(replacement).not_to be_valid
    expect(replacement.errors[:original_claim]).not_to be_empty
  end

  it "prevents claims and memberships from being moved between societies" do
    other_society = Society.create!(name: "Other society")
    invalid_claim = build_claim
    invalid_claim.society = other_society
    expect(invalid_claim).not_to be_valid
    expect(invalid_claim.errors[:submitter]).not_to be_empty
    expect(claim.update(society: other_society)).to be false
    expect(member.update(society: other_society)).to be false
  end

  it "prevents review state from being assigned directly or set at creation" do
    expect(claim.update(status: :approved, reviewer: officer, reviewed_at: Time.current)).to be false
    expect(society.reload.remaining_budget_cents).to eq(10_000)
    invalid_claim = build_claim
    invalid_claim.status = :approved
    expect(invalid_claim).not_to be_valid
  end

  def build_claim(**attributes)
    new_claim = society.expense_claims.new(
      { submitter: member, description: "Event supplies", amount_cents: 2_500 }.merge(attributes)
    )
    new_claim.receipts.attach(io: StringIO.new("Fictional receipt"), filename: "receipt.txt", content_type: "text/plain")
    new_claim
  end
end
