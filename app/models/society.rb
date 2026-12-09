class Society < ApplicationRecord
  has_many :memberships, dependent: :restrict_with_error
  has_many :users, through: :memberships
  has_many :expense_claims, dependent: :restrict_with_error

  validates :name, presence: true
  validates :remaining_budget_cents, numericality: { only_integer: true, greater_than_or_equal_to: 0 }

  def adjust_budget!(delta_cents)
    with_lock do
      update!(remaining_budget_cents: remaining_budget_cents + delta_cents)
    end
  end
end
