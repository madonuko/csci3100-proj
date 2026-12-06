require "rails_helper"

RSpec.describe User, type: :model do
  it "requires names and unique valid emails" do
    described_class.create!(name: "Member", email: "member@example.com", password: "secure-password")
    duplicate = described_class.new(name: "Other member", email: " MEMBER@EXAMPLE.COM ", password: "secure-password")
    expect(duplicate).not_to be_valid
    expect(duplicate.errors[:email]).to include("has already been taken")
    invalid = described_class.new(email: "invalid", password: "secure-password")
    expect(invalid).not_to be_valid
    expect(invalid.errors[:name]).not_to be_empty
    expect(invalid.errors[:email]).not_to be_empty
  end

  it "requires a password of at least 12 characters with matching confirmation" do
    user = described_class.new(name: "Member", email: "member@example.com")
    expect(user).not_to be_valid
    user.password = "short"
    expect(user).not_to be_valid
    user.password = "secure-password"
    user.password_confirmation = "different-password"
    expect(user).not_to be_valid
    user.password_confirmation = "secure-password"
    expect(user).to be_valid
  end

  it "hashes passwords rather than storing them in plaintext" do
    user = described_class.create!(name: "Member", email: "member@example.com", password: "secure-password")
    expect(user.password_digest).not_to eq("secure-password")
    expect(user.authenticate("secure-password")).to eq(user)
    expect(user.authenticate("wrong-password")).to be false
  end
end
