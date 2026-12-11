require "rails_helper"
require_relative "../../db/migrate/20261210000000_create_demo_root_account"

RSpec.describe "Account authentication", type: :request do
  it "signs in the migration-created demo account using root and root" do
    CreateDemoRootAccount.new.up
    account = User.find_by!(email: "root@example.com")
    post session_path, params: { email: " ROOT ", password: "root" }
    expect(response).to redirect_to(root_path)
    expect(account.sessions.count).to eq(1)
    get edit_account_path
    expect(response.body).to include(account.email)
  end

  it "requires authentication for society and account pages" do
    [ root_path, societies_path, new_society_path, edit_account_path ].each do |path|
      get path
      expect(response).to redirect_to(new_session_path)
    end
  end

  it "renders sign-in and registration pages" do
    get new_session_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Sign in")
    get new_registration_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Create an account")
  end

  it "registers accounts without accepting membership or officer privileges" do
    expect do
      post registration_path, params: {
        user: {
          name: "New member", email: " NEW@EXAMPLE.COM ", password: "secure-password",
          password_confirmation: "secure-password", role: "officer", society_id: 1
        }
      }
    end.to change(User, :count).by(1).and change(Session, :count).by(1)
    expect(response).to redirect_to(root_path)
    user = User.find_by!(email: "new@example.com")
    expect(user.memberships).to be_empty
    expect(user.authenticate("secure-password")).to eq(user)
    get root_path
    expect(response.body).to include("You do not belong to any societies yet")
  end

  it "rejects invalid registration and mismatched password confirmation" do
    expect do
      post registration_path, params: {
        user: { name: "", email: "invalid", password: "short", password_confirmation: "different" }
      }
    end.not_to change(User, :count)
    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("Please fix the following")
    expect(Session.count).to eq(0)
  end

  it "rejects duplicate email registrations" do
    create_user
    expect do
      post registration_path, params: {
        user: {
          name: "Other member", email: " MEMBER@EXAMPLE.COM ",
          password: "secure-password", password_confirmation: "secure-password"
        }
      }
    end.not_to change(User, :count)
    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("Email has already been taken")
  end

  it "signs in with a normalized email and a signed HTTP-only cookie" do
    user = create_user
    post session_path, params: { email: " MEMBER@EXAMPLE.COM ", password: "secure-password" }
    expect(response).to redirect_to(root_path)
    expect(user.sessions.count).to eq(1)
    cookie = response.headers["Set-Cookie"].to_s.downcase
    expect(cookie).to include("session_id=", "httponly", "samesite=lax")
    get edit_account_path
    expect(response.body).to include(user.email)
  end

  it "returns the same error for wrong passwords and unknown accounts" do
    create_user
    [ "member@example.com", "unknown@example.com" ].each do |email|
      expect do
        post session_path, params: { email: email, password: "wrong-password" }
      end.not_to change(Session, :count)
      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Invalid email or password")
    end
  end

  it "revokes the database session when signing out" do
    user = create_user
    sign_in(user)
    expect { delete session_path }.to change(Session, :count).by(-1)
    expect(response).to redirect_to(new_session_path)
    get root_path
    expect(response).to redirect_to(new_session_path)
  end

  it "rejects revoked and expired sessions" do
    user = create_user
    sign_in(user)
    user.sessions.last.destroy!
    get root_path
    expect(response).to redirect_to(new_session_path)

    sign_in(user)
    user.sessions.last.update!(created_at: 15.days.ago)
    get root_path
    expect(response).to redirect_to(new_session_path)
  end

  it "rejects unsigned session identifiers" do
    user = create_user
    session_record = user.sessions.create!
    cookies[:session_id] = session_record.id.to_s
    get root_path
    expect(response).to redirect_to(new_session_path)
  end

  it "redirects signed-in users away from registration and sign-in pages" do
    sign_in(create_user)
    [ new_session_path, new_registration_path ].each do |path|
      get path
      expect(response).to redirect_to(root_path)
    end
  end

  it "rate limits sign-in attempts" do
    cache = ActiveSupport::Cache::MemoryStore.new
    allow(SessionsController.cache_store).to receive(:increment) do |key, amount, **options|
      cache.increment(key, amount, **options)
    end
    10.times do
      post session_path, params: { email: "unknown@example.com", password: "wrong-password" }
      expect(response).to have_http_status(:unprocessable_content)
    end
    post session_path, params: { email: "unknown@example.com", password: "wrong-password" }
    expect(response).to redirect_to(new_session_path)
    follow_redirect!
    expect(response.body).to include("Too many attempts")
  end
end
