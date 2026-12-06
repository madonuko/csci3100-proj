class RegistrationsController < ApplicationController
  skip_before_action :require_authentication
  before_action :redirect_if_authenticated
  rate_limit to: 5, within: 1.hour, only: :create,
    with: -> { redirect_to new_registration_path, alert: "Too many attempts. Try again later.", status: :see_other }

  def new
    @user = User.new
  end

  def create
    @user = User.new(params.expect(user: %i[name email password password_confirmation]))
    if @user.save
      start_session(@user)
      redirect_to root_path, notice: "Your account is ready.", status: :see_other
    else
      render :new, status: :unprocessable_content
    end
  end
end
