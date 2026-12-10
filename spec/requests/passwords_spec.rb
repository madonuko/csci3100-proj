require "rails_helper"

RSpec.describe "Password reset", type: :request do
  include ActiveJob::TestHelper
  include ActiveSupport::Testing::TimeHelpers

  before do
    ActionMailer::Base.deliveries.clear
  end

  it "links to password reset from sign-in and renders the request form" do
    get new_session_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Forgot password?")

    get new_password_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Forgot your password?")
  end

  it "redirects signed-in users away from requesting a reset" do
    sign_in(create_user)
    get new_password_path
    expect(response).to redirect_to(root_path)

    post passwords_path, params: { email: "member@example.com" }
    expect(response).to redirect_to(root_path)
  end

  it "sends reset instructions for a known email and returns the same response for unknown emails" do
    user = create_user

    perform_enqueued_jobs do
      post passwords_path, params: { email: " MEMBER@EXAMPLE.COM " }
    end
    expect(response).to redirect_to(new_session_path)
    follow_redirect!
    expect(response.body).to include("Password reset instructions sent")
    expect(ActionMailer::Base.deliveries.size).to eq(1)
    mail = ActionMailer::Base.deliveries.last
    expect(mail.to).to eq([ user.email ])
    expect(mail.subject).to eq("Reset your password")

    ActionMailer::Base.deliveries.clear

    perform_enqueued_jobs do
      post passwords_path, params: { email: "unknown@example.com" }
    end
    expect(response).to redirect_to(new_session_path)
    follow_redirect!
    expect(response.body).to include("Password reset instructions sent")
    expect(ActionMailer::Base.deliveries).to be_empty
  end

  it "resets the password with a valid token, revokes existing sessions, and invalidates the token" do
    user = create_user
    user.sessions.create!
    token = user.password_reset_token

    get edit_password_path(token)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Reset password")

    patch password_path(token), params: {
      user: { password: "new-secure-password", password_confirmation: "new-secure-password" }
    }
    expect(response).to redirect_to(new_session_path)
    expect(user.reload.authenticate("new-secure-password")).to eq(user)
    expect(user.authenticate("secure-password")).to be false
    expect(user.sessions).to be_empty

    # Token is single-use once the password changes
    get edit_password_path(token)
    expect(response).to redirect_to(new_password_path)
  end

  it "rejects blank, short, or mismatched passwords on reset" do
    user = create_user
    token = user.password_reset_token

    [
      { password: "", password_confirmation: "" },
      { password: "short", password_confirmation: "short" },
      { password: "new-secure-password", password_confirmation: "different-password" }
    ].each do |attrs|
      patch password_path(token), params: { user: attrs }
      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Please fix the following")
    end

    expect(user.reload.authenticate("secure-password")).to eq(user)
  end

  it "rejects invalid and expired tokens" do
    get edit_password_path("invalid-token")
    expect(response).to redirect_to(new_password_path)
    follow_redirect!
    expect(response.body).to include("Password reset link is invalid or has expired")

    user = create_user
    token = user.password_reset_token
    travel 16.minutes do
      get edit_password_path(token)
      expect(response).to redirect_to(new_password_path)
    end
  end

  it "rate limits password reset requests" do
    cache = ActiveSupport::Cache::MemoryStore.new
    allow(PasswordsController.cache_store).to receive(:increment) do |key, amount, **options|
      cache.increment(key, amount, **options)
    end

    10.times do
      post passwords_path, params: { email: "unknown@example.com" }
      expect(response).to redirect_to(new_session_path)
    end

    post passwords_path, params: { email: "unknown@example.com" }
    expect(response).to redirect_to(new_password_path)
    follow_redirect!
    expect(response.body).to include("Too many attempts")
  end
end
