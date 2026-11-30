class Membership < ApplicationRecord
  belongs_to :user
  belongs_to :society
  has_many :expense_claims, foreign_key: :submitter_id, inverse_of: :submitter,
    dependent: :restrict_with_error
  has_many :reviewed_claims, class_name: "ExpenseClaim", foreign_key: :reviewer_id,
    inverse_of: :reviewer, dependent: :restrict_with_error

  enum :role, { member: "member", officer: "officer" }, default: :member, validate: true

  validates :user_id, uniqueness: { scope: :society_id }
  validate :identity_cannot_change, on: :update

  private

  def identity_cannot_change
    if will_save_change_to_user_id? || will_save_change_to_society_id?
      errors.add(:base, "Membership user and society cannot be changed")
    end
  end
end
