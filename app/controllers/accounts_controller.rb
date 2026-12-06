class AccountsController < ApplicationController
  def edit
    @user = current_user
  end

  def update
    @user = current_user
    attributes = params.expect(user: %i[name email password password_confirmation])
    if attributes[:password].blank? && attributes[:password_confirmation].blank?
      attributes = attributes.except(:password, :password_confirmation)
    end

    @user.with_lock do
      unless @user.authenticate(params[:current_password].to_s)
        @user.errors.add(:base, "Current password is incorrect")
        raise ActiveRecord::RecordInvalid, @user
      end
      @user.update!(attributes)
      @user.sessions.destroy_all
      start_session(@user)
    end
    redirect_to edit_account_path, notice: "Account updated. Other sessions have been signed out.", status: :see_other
  rescue ActiveRecord::RecordInvalid
    render :edit, status: :unprocessable_content
  end
end
