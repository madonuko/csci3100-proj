module ExpenseClaims
  class ApprovalsController < TransitionsController
    before_action :require_officer

    def create
      transition_claim(notice: "Claim approved.") { @claim.approve!(officer: @membership) }
    end
  end
end
