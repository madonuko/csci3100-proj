module Authentication
  extend ActiveSupport::Concern

  included do
    before_action :resume_session
    before_action :require_authentication
    helper_method :current_user
  end

  private

  def current_user
    Current.user
  end

  def resume_session
    Current.session = Session.active.find_by(id: cookies.signed[:session_id])
  end

  def require_authentication
    redirect_to new_session_path, alert: "Please sign in to continue." unless current_user
  end

  def redirect_if_authenticated
    redirect_to root_path if current_user
  end

  def start_session(user)
    reset_session
    Current.session = user.sessions.create!(
      ip_address: request.remote_ip, user_agent: request.user_agent
    )
    cookies.signed[:session_id] = {
      value: Current.session.id,
      expires: 2.weeks.from_now,
      httponly: true,
      same_site: :lax,
      secure: Rails.env.production?
    }
  end

  def end_session
    Current.session&.destroy!
    Current.session = nil
    cookies.delete(:session_id)
    reset_session
  end
end
