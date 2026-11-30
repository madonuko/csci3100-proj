require "test_helper"

class ExpenseClaimTest < ActiveSupport::TestCase
  setup do
    @society = Society.create!(name: "Computer Science Society", remaining_budget_cents: 10_000)
    @member = @society.memberships.create!(user: User.create!(name: "Member", email: "member@example.com"))
    @officer = @society.memberships.create!(
      user: User.create!(name: "Officer", email: "officer@example.com"), role: :officer
    )
    @claim = build_claim
    @claim.save!
  end

  test "claims require positive integer amounts and receipts" do
    claim = @society.expense_claims.new(submitter: @member, description: "Supplies", amount_cents: 0)
    assert_not claim.valid?
    assert claim.errors[:amount_cents].any?
    assert claim.errors[:receipts].any?
    claim.amount_cents = 1.5
    assert_not claim.valid?
  end

  test "approval deducts the budget exactly once" do
    stale_claim = ExpenseClaim.find(@claim.id)
    @claim.approve!(officer: @officer)
    assert @claim.approved?
    assert_equal @officer, @claim.reviewer
    assert_not_nil @claim.reviewed_at
    assert_equal 7_500, @society.reload.remaining_budget_cents

    assert_raises(ActiveRecord::RecordInvalid) { stale_claim.approve!(officer: @officer) }
    assert_equal 7_500, @society.reload.remaining_budget_cents
  end

  test "approval checks the current budget rather than a cached value" do
    Society.find(@society.id).update!(remaining_budget_cents: 2_000)
    assert_equal 10_000, @society.remaining_budget_cents
    assert_raises(ActiveRecord::RecordInvalid) { @claim.approve!(officer: @officer) }
    assert @claim.reload.submitted?
    assert_equal 2_000, @society.reload.remaining_budget_cents
  end

  test "a claim equal to the remaining budget can be approved" do
    @society.update!(remaining_budget_cents: @claim.amount_cents)
    @claim.approve!(officer: @officer)
    assert_equal 0, @society.reload.remaining_budget_cents
  end

  test "a second claim cannot overspend the shared budget" do
    other_claim = build_claim(amount_cents: 8_000)
    other_claim.save!
    @claim.approve!(officer: @officer)
    assert_raises(ActiveRecord::RecordInvalid) { other_claim.approve!(officer: @officer) }
    assert other_claim.reload.submitted?
    assert_equal 7_500, @society.reload.remaining_budget_cents
  end

  test "members and officers from another society cannot review" do
    foreign_society = Society.create!(name: "Other society")
    foreign_officer = foreign_society.memberships.create!(user: @officer.user, role: :officer)
    [ @member, foreign_officer, nil ].each do |reviewer|
      assert_raises(ActiveRecord::RecordInvalid) { @claim.approve!(officer: reviewer) }
      assert_raises(ActiveRecord::RecordInvalid) { @claim.reject!(officer: reviewer) }
      assert_raises(ActiveRecord::RecordInvalid) { @claim.request_revisions!(officer: reviewer) }
    end
  end

  test "revoked officers cannot review through stale objects" do
    stale_officer = Membership.find(@officer.id)
    @officer.update!(role: :member)
    assert_raises(ActiveRecord::RecordInvalid) { @claim.approve!(officer: stale_officer) }
  end

  test "officers cannot approve their own claims" do
    @member.update!(role: :officer)
    assert_raises(ActiveRecord::RecordInvalid) { @claim.approve!(officer: @member) }
    assert_equal 10_000, @society.reload.remaining_budget_cents
  end

  test "approved claims cannot be edited deleted or reviewed again" do
    @claim.approve!(officer: @officer)
    assert_not @claim.update(description: "Changed", amount_cents: 1)
    @claim.reload
    assert_not @claim.destroy
    assert_raises(ActiveRecord::RecordInvalid) { @claim.reject!(officer: @officer) }
    assert_raises(ActiveRecord::RecordInvalid) { @claim.request_revisions!(officer: @officer) }
    assert_raises(ActiveRecord::RecordInvalid) { @claim.resubmit! }
    assert_equal 2_500, @claim.reload.amount_cents
  end

  test "approved claims cannot have receipts attached through the model" do
    @claim.approve!(officer: @officer)
    assert_nil @claim.receipts.attach(io: StringIO.new("Another receipt"), filename: "another.txt")
    assert_equal 1, @claim.reload.receipts.count
  end

  test "stale instances cannot edit or delete a claim after approval" do
    stale_claim = ExpenseClaim.find(@claim.id)
    @claim.approve!(officer: @officer)
    assert_raises(ActiveRecord::StaleObjectError) { stale_claim.update!(description: "Stale edit") }
    assert_raises(ActiveRecord::StaleObjectError) { stale_claim.destroy! }
    assert_equal "Event supplies", @claim.reload.description
  end

  test "failed claim validation rolls back the budget deduction" do
    @claim.reload.receipts.purge
    assert_raises(ActiveRecord::RecordInvalid) { @claim.approve!(officer: @officer) }
    assert_equal 10_000, @society.reload.remaining_budget_cents
    assert @claim.reload.submitted?
  end

  test "members can edit and resubmit when revisions are requested" do
    @claim.request_revisions!(officer: @officer, note: "Clarify the purchase")
    assert @claim.revision_requested?
    assert_equal "Clarify the purchase", @claim.review_note
    @claim.update!(description: "Clarified supplies", amount_cents: 3_000)
    @claim.resubmit!
    assert @claim.submitted?
    assert_nil @claim.reviewer
    assert_nil @claim.reviewed_at
    assert_nil @claim.review_note
    @claim.approve!(officer: @officer)
    assert_equal 7_000, @society.reload.remaining_budget_cents
  end

  test "rejected claims can be copied with an original reference" do
    @claim.reject!(officer: @officer, note: "Incorrect receipt")
    assert_raises(ActiveRecord::RecordInvalid) { @claim.resubmit! }
    replacement = @claim.new_claim_from_rejection
    assert replacement.new_record?
    assert replacement.submitted?
    assert_equal @claim, replacement.original_claim
    assert_equal @member, replacement.submitter
    assert_not replacement.receipts.attached?
    replacement.receipts.attach(io: StringIO.new("Corrected receipt"), filename: "corrected.txt")
    replacement.save!
    assert_equal [ replacement ], @claim.replacement_claims.to_a
    assert_equal 10_000, @society.reload.remaining_budget_cents
  end

  test "claims cannot reference another member's rejected claim" do
    @claim.reject!(officer: @officer)
    replacement = build_claim(submitter: @officer)
    replacement.original_claim = @claim
    assert_not replacement.valid?
    assert replacement.errors[:original_claim].any?
  end

  test "claims and memberships cannot be moved between societies" do
    other_society = Society.create!(name: "Other society")
    claim = build_claim
    claim.society = other_society
    assert_not claim.valid?
    assert claim.errors[:submitter].any?
    assert_not @claim.update(society: other_society)
    assert_not @member.update(society: other_society)
  end

  test "review state cannot be assigned directly or set at creation" do
    assert_not @claim.update(status: :approved, reviewer: @officer, reviewed_at: Time.current)
    assert_equal 10_000, @society.reload.remaining_budget_cents
    claim = build_claim
    claim.status = :approved
    assert_not claim.valid?
  end

  private

  def build_claim(**attributes)
    claim = @society.expense_claims.new(
      { submitter: @member, description: "Event supplies", amount_cents: 2_500 }.merge(attributes)
    )
    claim.receipts.attach(io: StringIO.new("Fictional receipt"), filename: "receipt.txt", content_type: "text/plain")
    claim
  end
end
