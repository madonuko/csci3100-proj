module ExpenseClaims
  class TransitionsController < BaseController
    before_action :set_claim

    private

    def set_claim
      super(param_key: :expense_claim_id)
    end

    def transition_claim(notice:)
      yield
      redirect_to_claim(notice: notice)
    rescue ActiveRecord::RecordInvalid => error
      redirect_to_claim(alert: error.record.errors.full_messages.to_sentence)
    end

    def review_note
      params[:review_note].to_s.strip.presence
    end
  end
end
