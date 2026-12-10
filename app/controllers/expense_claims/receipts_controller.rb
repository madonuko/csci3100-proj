module ExpenseClaims
  class ReceiptsController < BaseController
    before_action :set_claim

    def show
      receipt = @claim.receipts.find(params[:id])
      send_data receipt.download, filename: receipt.filename.to_s,
        type: receipt.content_type || "application/octet-stream", disposition: :attachment
    end

    private

    def set_claim
      super(param_key: :expense_claim_id)
    end
  end
end
