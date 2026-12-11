class PasswordsController < ApplicationController
  skip_before_action :require_authentication
  before_action :redirect_if_authenticated, only: %i[new create]
  before_action :set_user_by_token, only: %i[edit update]
  rate_limit to: 10, within: 3.minutes, only: :create,
    with: -> { redirect_to new_password_path, alert: "Too many attempts. Try again later.", status: :see_other }

  def new
  end

  def create
    if (user = User.find_by(email: params[:email].to_s.strip.downcase))
      PasswordsMailer.reset(user).deliver_later
    end

    redirect_to new_session_path,
      notice: "Password reset instructions sent (if an account with that email address exists).",
      status: :see_other
  end

  def edit
  end

  def update
    attributes = params.expect(user: %i[password password_confirmation])
    if attributes[:password].blank?
      @user.errors.add(:password, :blank)
      return render :edit, status: :unprocessable_content
    end

    @user.with_lock do
      @user.update!(attributes)
      @user.sessions.destroy_all
    end
    end_session if current_user == @user
    redirect_to new_session_path, notice: "Password has been reset.", status: :see_other
  rescue ActiveRecord::RecordInvalid
    render :edit, status: :unprocessable_content
  end

  private

  def set_user_by_token
    @user = User.find_by_password_reset_token!(params[:token])
  rescue ActiveSupport::MessageVerifier::InvalidSignature
    redirect_to new_password_path, alert: "Password reset link is invalid or has expired.", status: :see_other
  end
end
