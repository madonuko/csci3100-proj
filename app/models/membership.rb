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
  validate :society_keeps_an_officer, on: :update
  before_destroy :prevent_removing_last_officer

  private

  def society_keeps_an_officer
    if role_in_database == "officer" && will_save_change_to_role? && !officer?
      society.with_lock do
        errors.add(:role, "cannot remove the society's last officer") unless other_officers_exist?
      end
    end
  end

  def prevent_removing_last_officer
    society.with_lock do
      if role_in_database == "officer" && !other_officers_exist?
        errors.add(:base, "Cannot remove the society's last officer")
        throw :abort
      end
    end
  end

  def other_officers_exist?
    society.memberships.officer.where.not(id: id).exists?
  end

  def identity_cannot_change
    if will_save_change_to_user_id? || will_save_change_to_society_id?
      errors.add(:base, "Membership user and society cannot be changed")
    end
  end
end
