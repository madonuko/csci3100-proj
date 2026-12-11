class SessionsController < ApplicationController
  skip_before_action :require_authentication, only: %i[new create]
  before_action :redirect_if_authenticated, only: %i[new create]
  rate_limit to: 10, within: 3.minutes, only: :create,
    with: -> { redirect_to new_session_path, alert: "Too many attempts. Try again later.", status: :see_other }

  def new
  end

  def create
    email = params[:email].to_s.strip.downcase
    email = "root@example.com" if email == "root"
    user = User.authenticate_by(email: email, password: params[:password])
    if user
      start_session(user)
      redirect_to root_path, notice: "Signed in successfully.", status: :see_other
    else
      flash.now[:alert] = "Invalid email or password."
      render :new, status: :unprocessable_content
    end
  end

  def destroy
    end_session
    redirect_to new_session_path, notice: "Signed out.", status: :see_other
  end
end
