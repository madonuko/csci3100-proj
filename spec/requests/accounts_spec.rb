require "rails_helper"

RSpec.describe "Account settings", type: :request do
  let(:user) { create_user }

  before { sign_in(user) }

  it "renders the current user's account" do
    get edit_account_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include(user.name, user.email, "Current password")
  end

  it "requires the current password to change account details" do
    patch account_path, params: {
      current_password: "wrong-password", user: { name: "Changed", email: "changed@example.com" }
    }
    expect(response).to have_http_status(:unprocessable_content)
    expect(user.reload.name).to eq("Member")
    expect(user.email).to eq("member@example.com")
    expect(response.body).to include("Current password is incorrect")
  end

  it "updates details and replaces all old sessions without requiring a new password" do
    previous_session_ids = [ user.sessions.last.id, user.sessions.create!.id ]
    patch account_path, params: {
      current_password: "secure-password",
      user: { name: "Changed", email: " CHANGED@EXAMPLE.COM ", password: "", password_confirmation: "" }
    }
    expect(response).to redirect_to(edit_account_path)
    expect(user.reload.name).to eq("Changed")
    expect(user.email).to eq("changed@example.com")
    expect(user.authenticate("secure-password")).to eq(user)
    expect(user.sessions.where(id: previous_session_ids)).to be_empty
    expect(user.sessions.count).to eq(1)
    get edit_account_path
    expect(response).to have_http_status(:ok)
  end

  it "changes the password and revokes old sessions" do
    old_session = user.sessions.last
    patch account_path, params: {
      current_password: "secure-password",
      user: { password: "new-secure-password", password_confirmation: "new-secure-password" }
    }
    expect(response).to redirect_to(edit_account_path)
    expect(user.reload.authenticate("secure-password")).to be false
    expect(user.authenticate("new-secure-password")).to eq(user)
    expect(Session.exists?(old_session.id)).to be false
  end

  it "rejects invalid changes without revoking the current session" do
    session_record = user.sessions.last
    patch account_path, params: {
      current_password: "secure-password",
      user: { email: "invalid", password: "short", password_confirmation: "different" }
    }
    expect(response).to have_http_status(:unprocessable_content)
    expect(user.reload.email).to eq("member@example.com")
    expect(user.authenticate("secure-password")).to eq(user)
    expect(Session.exists?(session_record.id)).to be true
  end

  it "ignores another user's id and membership attributes" do
    other_user = create_user(email: "other@example.com", name: "Other member")
    patch account_path, params: {
      current_password: "secure-password",
      user: { id: other_user.id, name: "Changed", role: "officer", memberships_attributes: [ { role: "officer" } ] }
    }
    expect(response).to redirect_to(edit_account_path)
    expect(user.reload.name).to eq("Changed")
    expect(user.memberships).to be_empty
    expect(other_user.reload.name).to eq("Other member")
  end
end
