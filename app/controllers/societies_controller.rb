class SocietiesController < ApplicationController
  before_action :set_society, only: :show

  def index
    @memberships = current_user.memberships.includes(:society).order("societies.name")
  end

  def show
    @memberships = @society.memberships.includes(:user).order("users.name")
  end

  def new
    @society = Society.new
  end

  def create
    @society = Society.new(params.expect(society: %i[name remaining_budget_cents]))
    Society.transaction do
      @society.save!
      @society.memberships.create!(user: current_user, role: :officer)
    end
    redirect_to @society, notice: "Society created. You are its first officer.", status: :see_other
  rescue ActiveRecord::RecordInvalid
    render :new, status: :unprocessable_content
  end

  private

  def set_society
    @membership = current_user.memberships.find_by!(society_id: params[:id])
    @society = @membership.society
  end
end
