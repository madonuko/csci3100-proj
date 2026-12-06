require "rails_helper"

RSpec.describe Society, type: :model do
  it "rejects negative or fractional budgets" do
    expect(described_class.new(name: "Society", remaining_budget_cents: -1)).not_to be_valid
    expect(described_class.new(name: "Society", remaining_budget_cents: 1.5)).not_to be_valid
  end
end
