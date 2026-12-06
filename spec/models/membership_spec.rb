require "rails_helper"

RSpec.describe Membership, type: :model do
  it "scopes roles by society and permits only one membership per user and society" do
    user = User.create!(name: "Member", email: " MEMBER@EXAMPLE.COM ", password: "secure-password")
    expect(user.email).to eq("member@example.com")
    society = Society.create!(name: "First society")
    membership = society.memberships.create!(user: user)
    expect(membership).to be_member
    expect(society.memberships.new(user: user, role: :officer)).not_to be_valid

    other_society = Society.create!(name: "Second society")
    expect(other_society.memberships.create!(user: user, role: :officer)).to be_officer
    membership.role = :unknown
    expect(membership).not_to be_valid
  end

  it "prevents the last officer from being demoted or deleted" do
    society = Society.create!(name: "Society")
    user = User.create!(name: "Officer", email: "officer@example.com", password: "secure-password")
    membership = society.memberships.create!(user: user, role: :officer)
    expect(membership.update(role: :member)).to be false
    membership.reload
    expect(membership.destroy).to be false
    expect(membership.reload).to be_officer
  end

  it "allows an officer without claim history to be removed when another officer remains" do
    society = Society.create!(name: "Society")
    first_user = User.create!(name: "First", email: "first@example.com", password: "secure-password")
    second_user = User.create!(name: "Second", email: "second@example.com", password: "secure-password")
    first = society.memberships.create!(user: first_user, role: :officer)
    society.memberships.create!(user: second_user, role: :officer)
    expect { first.destroy! }.to change(society.memberships.officer, :count).from(2).to(1)
  end
end
