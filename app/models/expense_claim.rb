class ExpenseClaim < ApplicationRecord
  belongs_to :society
  belongs_to :submitter, class_name: "Membership", inverse_of: :expense_claims
  belongs_to :reviewer, class_name: "Membership", inverse_of: :reviewed_claims, optional: true
  belongs_to :original_claim, class_name: "ExpenseClaim", optional: true
  has_many :replacement_claims, class_name: "ExpenseClaim", foreign_key: :original_claim_id,
    inverse_of: :original_claim, dependent: :restrict_with_error
  has_many_attached :receipts

  enum :status, {
    submitted: "submitted",
    revision_requested: "revision_requested",
    rejected: "rejected",
    approved: "approved"
  }, default: :submitted, validate: true

  validates :description, presence: true
  validates :amount_cents, numericality: { only_integer: true, greater_than: 0 }
  validate :receipts_are_present
  validate :memberships_belong_to_society
  validate :original_claim_is_valid
  validate :workflow_is_valid
  validate :approved_claim_is_immutable, on: :update
  before_destroy :prevent_approved_destruction

  def approve!(officer:)
    # Lock the shared budget before the claim; both writes roll back together.
    society.with_lock do
      with_lock do
        officer = authorize_review!(officer)
        if officer.user_id == submitter.user_id
          invalid_workflow!("Members cannot approve their own claims")
        end
        if amount_cents > society.remaining_budget_cents
          invalid_workflow!("Claim exceeds the society's remaining budget")
        end

        society.update!(remaining_budget_cents: society.remaining_budget_cents - amount_cents)
        transition_to!(:approved, reviewer: officer, reviewed_at: Time.current)
      end
    end
  end

  def reject!(officer:, note: nil)
    review!(officer, :rejected, note)
  end

  def request_revisions!(officer:, note: nil)
    review!(officer, :revision_requested, note)
  end

  def resubmit!
    with_lock do
      invalid_workflow!("Only claims awaiting revisions can be resubmitted") unless revision_requested?
      transition_to!(:submitted, reviewer: nil, reviewed_at: nil, review_note: nil)
    end
  end

  def new_claim_from_rejection
    invalid_workflow!("Only rejected claims can be used for a new claim") unless persisted? && rejected?

    self.class.new(
      society: society, submitter: submitter, original_claim: self,
      description: description, amount_cents: amount_cents
    )
  end

  private

  def review!(officer, status, note)
    with_lock do
      officer = authorize_review!(officer)
      transition_to!(status, reviewer: officer, reviewed_at: Time.current, review_note: note)
    end
  end

  def authorize_review!(officer)
    # Reload so a revoked role cannot be used through a stale membership object.
    officer = Membership.find_by(id: officer&.id)
    unless officer&.officer? && officer.society_id == society_id
      invalid_workflow!("Only officers of this society can review claims")
    end
    invalid_workflow!("Only submitted claims can be reviewed") unless submitted?
    officer
  end

  def transition_to!(status, **attributes)
    @workflow_transition = true
    update!(attributes.merge(status: status))
  ensure
    @workflow_transition = false
  end

  def invalid_workflow!(message)
    errors.add(:base, message)
    raise ActiveRecord::RecordInvalid, self
  end

  def receipts_are_present
    errors.add(:receipts, "must include at least one receipt") unless receipts.attached?
  end

  def memberships_belong_to_society
    errors.add(:submitter, "must belong to this society") if submitter && submitter.society_id != society_id
    errors.add(:reviewer, "must belong to this society") if reviewer && reviewer.society_id != society_id
  end

  def original_claim_is_valid
    return unless original_claim

    unless original_claim.persisted? && original_claim.rejected? &&
        original_claim.society_id == society_id && original_claim.submitter_id == submitter_id &&
        original_claim.id != id
      errors.add(:original_claim, "must be a rejected claim by the same member in this society")
    end
  end

  def workflow_is_valid
    if new_record?
      unless submitted? && reviewer.nil? && reviewed_at.nil? && review_note.nil?
        errors.add(:status, "must start as submitted without a review")
      end
    else
      if will_save_change_to_society_id? || will_save_change_to_submitter_id? || will_save_change_to_original_claim_id?
        errors.add(:base, "Claim society, submitter, and original reference cannot be changed")
      end
      unless @workflow_transition
        if will_save_change_to_status? || will_save_change_to_reviewer_id? ||
            will_save_change_to_reviewed_at? || will_save_change_to_review_note?
          errors.add(:status, "must be changed through the claim workflow")
        end
      end
    end
  end

  def approved_claim_is_immutable
    if status_in_database == "approved" && (has_changes_to_save? || attachment_changes.any?)
      errors.add(:base, "Approved claims cannot be edited")
    end
  end

  def prevent_approved_destruction
    if approved?
      errors.add(:base, "Approved claims cannot be deleted")
      throw :abort
    end
  end
end
