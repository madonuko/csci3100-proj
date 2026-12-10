class ExpenseClaimsController < ExpenseClaims::BaseController
  before_action :set_claim, only: %i[show edit update]
  before_action :require_submitter, only: %i[edit update]
  before_action :require_revision_requested, only: %i[edit update]

  def index
    @claims = @society.expense_claims.includes(submitter: :user).order(created_at: :desc, id: :desc)
    @claims = @claims.where(submitter: @membership) if params[:scope] == "mine"
    if params[:status].present?
      return head :bad_request unless ExpenseClaim.statuses.key?(params[:status])

      @claims = @claims.where(status: params[:status])
    end
  end

  def show
  end

  def new
    @claim = build_new_claim
  end

  def create
    attributes, receipts = extract_claim_params(include_original: true)
    original_claim = find_owned_claim(attributes[:original_claim_id]) if attributes[:original_claim_id].present?

    @claim = @membership.expense_claims.new(
      attributes.except(:original_claim_id).merge(society: @society, original_claim: original_claim)
    )
    @claim.receipts.attach(receipts) if receipts.present?

    if @claim.save
      redirect_to_claim(notice: "Expense claim submitted.")
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
  end

  def update
    attributes, receipts = extract_claim_params

    if save_claim_update(attributes, receipts)
      redirect_to_claim(notice: "Claim updated.")
    else
      render :edit, status: :unprocessable_content
    end
  rescue ActiveRecord::StaleObjectError
    @claim.reload
    message = "This claim changed while you were editing. Review the current details and try again."
    if @claim.revision_requested?
      @claim.errors.add(:base, message)
      render :edit, status: :conflict
    else
      redirect_to_claim(alert: message)
    end
  end

  private

  def require_revision_requested
    return if @claim.revision_requested?

    redirect_to_claim(alert: "Only claims awaiting revisions can be edited.")
  end

  def build_new_claim
    return @membership.expense_claims.new(society: @society) if params[:original_claim_id].blank?

    original = find_owned_claim(params[:original_claim_id])
    raise ActiveRecord::RecordNotFound unless original.rejected?

    original.new_claim_from_rejection
  end

  def extract_claim_params(include_original: false)
    permitted = [ :description, :amount_cents, { receipts: [] } ]
    permitted << :original_claim_id if include_original
    permitted << :lock_version unless include_original

    attributes = params.expect(expense_claim: permitted)
    receipts = attributes.delete(:receipts)&.compact_blank
    [ attributes, receipts ]
  end

  def save_claim_update(attributes, receipts)
    saved = false

    @claim.transaction do
      next unless @claim.update(attributes)

      if receipts.present? && !@claim.receipts.attach(receipts)
        raise ActiveRecord::Rollback
      end

      saved = true
    end

    saved
  end
end
