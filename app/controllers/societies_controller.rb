class SocietiesController < ApplicationController
  before_action :set_society, only: :show
  before_action :require_society_officer, only: %i[edit update]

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

  def edit
  end

  def update
    if @society.update(params.expect(society: %i[name remaining_budget_cents lock_version]))
      redirect_to @society, notice: "Society updated.", status: :see_other
    else
      render :edit, status: :unprocessable_content
    end
  rescue ActiveRecord::StaleObjectError
    @society.reload
    @society.errors.add(:base, "Society was updated by someone else. Please review the current values and try again.")
    render :edit, status: :unprocessable_content
  end

  private

  def set_society
    @membership = current_user.memberships.find_by!(society_id: params[:id])
    @society = @membership.society
  end

  def require_society_officer
    @membership = current_user.memberships.officer.find_by!(society_id: params[:id])
    @society = @membership.society
  end
end
