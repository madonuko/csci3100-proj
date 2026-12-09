module ExpenseClaims
  class BaseController < ApplicationController
    before_action :set_society_membership

    private

    def set_society_membership
      @membership = current_user.memberships.find_by!(society_id: params[:society_id])
      @society = @membership.society
    end

    def set_claim(param_key: :id)
      @claim = @society.expense_claims.find(params.fetch(param_key))
    end

    def find_owned_claim(id)
      @membership.expense_claims.find(id)
    end

    def require_submitter
      raise ActiveRecord::RecordNotFound unless @claim.submitter_id == @membership.id
    end

    def require_officer
      raise ActiveRecord::RecordNotFound unless @membership.officer?
    end

    def redirect_to_claim(claim = @claim, **flash_options)
      redirect_to society_expense_claim_path(@society, claim), **flash_options, status: :see_other
    end
  end
end
