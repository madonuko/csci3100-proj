require "rails_helper"
require_relative "../../db/demo_data"

RSpec.describe DemoData, type: :model do
  it "seeds two isolated societies with both roles and fictional claims" do
    expect { described_class.load! }.to change(Society, :count).by(2).and change(ExpenseClaim, :count).by(12)

    [ "Demo Computer Society", "Demo Music Society" ].each do |name|
      society = Society.find_by!(name: name)
      expect(society.memberships.member.count).to eq(1)
      expect(society.memberships.officer.count).to eq(1)
      expect(society.expense_claims.group(:status).count).to eq(
        "submitted" => 3, "approved" => 1, "rejected" => 1, "revision_requested" => 1
      )
      expect(society.remaining_budget_cents).to eq(95_000)
      expect(society.expense_claims.all? { |claim| claim.receipts.attached? }).to be true
    end
    first, second = Society.where(name: [ "Demo Computer Society", "Demo Music Society" ]).order(:name)
    expect(first.users.pluck(:id) & second.users.pluck(:id)).to be_empty
  end

  it "does not reset passwords budgets roles or edited claims when reseeded" do
    described_class.load!
    society = Society.find_by!(name: "Demo Computer Society")
    officer = society.memberships.officer.sole.user
    officer.update!(password: "changed-demo-password")
    society.update!(remaining_budget_cents: 12_345)
    claim = society.expense_claims.revision_requested.sole
    claim.update!(description: "Edited during the demonstration")
    membership = society.memberships.member.sole
    membership.update!(role: :officer)
    counts = [ User.count, Society.count, Membership.count, ExpenseClaim.count, ActiveStorage::Blob.count ]

    described_class.load!

    expect([ User.count, Society.count, Membership.count, ExpenseClaim.count, ActiveStorage::Blob.count ]).to eq(counts)
    expect(officer.reload.authenticate("changed-demo-password")).to eq(officer)
    expect(society.reload.remaining_budget_cents).to eq(12_345)
    expect(claim.reload.description).to eq("Edited during the demonstration")
    expect(membership.reload).to be_officer
  end

  it "preserves existing account credentials when creating a new demo society" do
    user = User.create!(
      name: "Existing officer", email: "computer.officer@example.com", password: "existing-password"
    )
    described_class.load!
    expect(user.reload.name).to eq("Existing officer")
    expect(user.authenticate("existing-password")).to eq(user)
    expect(user.memberships.officer.count).to eq(1)
  end
end
