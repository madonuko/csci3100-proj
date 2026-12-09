module ExpenseClaims
  class ResubmissionsController < TransitionsController
    before_action :require_submitter

    def create
      transition_claim(notice: "Claim resubmitted.") { @claim.resubmit! }
    end
  end
end
