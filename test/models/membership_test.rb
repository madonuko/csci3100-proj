require "test_helper"

class MembershipTest < ActiveSupport::TestCase
  test "membership roles are society scoped and unique per user and society" do
    user = User.create!(name: "Member", email: " MEMBER@EXAMPLE.COM ")
    assert_equal "member@example.com", user.email
    society = Society.create!(name: "First society")
    membership = society.memberships.create!(user: user)
    assert membership.member?
    assert_not society.memberships.new(user: user, role: :officer).valid?

    other_society = Society.create!(name: "Second society")
    assert other_society.memberships.create!(user: user, role: :officer).officer?
    membership.role = :unknown
    assert_not membership.valid?
  end

  test "society budgets cannot be negative or fractional" do
    assert_not Society.new(name: "Society", remaining_budget_cents: -1).valid?
    assert_not Society.new(name: "Society", remaining_budget_cents: 1.5).valid?
  end

  test "users require names and unique valid emails" do
    User.create!(name: "Member", email: "member@example.com")
    assert_not User.new(name: "Other member", email: " MEMBER@EXAMPLE.COM ").valid?
    assert_not User.new(email: "invalid").valid?
  end
end
