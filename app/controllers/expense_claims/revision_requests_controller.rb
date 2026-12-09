module ExpenseClaims
  class RevisionRequestsController < TransitionsController
    before_action :require_officer

    def create
      transition_claim(notice: "Revision requested.") do
        @claim.request_revisions!(officer: @membership, note: review_note)
      end
    end
  end
end
