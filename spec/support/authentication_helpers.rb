module AuthenticationHelpers
  def create_user(email: "member@example.com", name: "Member", **attributes)
    User.create!(name: name, email: email, password: "secure-password", **attributes)
  end

  def sign_in(user, password: "secure-password")
    post session_path, params: { email: user.email, password: password }
    expect(response).to redirect_to(root_path)
  end
end
