module ExpenseClaims
  class RejectionsController < TransitionsController
    before_action :require_officer

    def create
      transition_claim(notice: "Claim rejected.") { @claim.reject!(officer: @membership, note: review_note) }
    end
  end
end
