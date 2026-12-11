require "rails_helper"
require_relative "../../db/migrate/20261210000000_create_demo_root_account"

RSpec.describe CreateDemoRootAccount, type: :model do
  let(:migration) { described_class.new }

  before { User.find_by(email: "root@example.com")&.destroy! }

  it "creates the root demo account with a hashed password" do
    expect { migration.up }.to change(User, :count).by(1)
    account = User.find_by!(email: "root@example.com")
    expect(account.name).to eq("root")
    expect(account.password_digest).not_to eq("root")
    expect(account.authenticate("root")).to eq(account)
    expect(account.memberships).to be_empty
  end

  it "does not recreate or reset an existing account" do
    account = User.create!(name: "Updated root", email: "root@example.com", password: "changed-password")
    expect { 2.times { migration.up } }.not_to change(User, :count)
    expect(account.reload.name).to eq("Updated root")
    expect(account.authenticate("changed-password")).to eq(account)
    expect(account.authenticate("root")).to be false
  end
end
