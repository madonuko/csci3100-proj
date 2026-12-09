module Societies
  class BudgetAdjustmentsController < ApplicationController
    before_action :require_society_officer

    def create
      attrs = params.expect(budget_adjustment: %i[operation amount_cents])
      amount_cents = Integer(attrs[:amount_cents].to_s, 10)
      raise ArgumentError, "Amount must be positive" unless amount_cents.positive?

      delta = case attrs[:operation]
      when "add" then amount_cents
      when "deduct" then -amount_cents
      else raise ArgumentError, "Invalid budget adjustment operation"
      end

      @society.adjust_budget!(delta)
      redirect_to @society, notice: "Budget updated.", status: :see_other
    rescue ArgumentError
      redirect_to @society, alert: "Enter a valid positive amount in cents.", status: :see_other
    rescue ActiveRecord::RecordInvalid => e
      redirect_to @society, alert: e.record.errors.full_messages.to_sentence, status: :see_other
    end

    private

    def require_society_officer
      membership = current_user.memberships.officer.find_by!(society_id: params[:society_id])
      @society = membership.society
    end
  end
end
