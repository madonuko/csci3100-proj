require "rails_helper"
require_relative "../../db/migrate/20261210000000_create_demo_root_account"

RSpec.describe "Account and society pages", type: :system do
  before { driven_by(:rack_test) }

  it "accepts the root demo username without email-format validation" do
    CreateDemoRootAccount.new.up
    visit new_session_path
    fill_in "Email or username", with: "root"
    fill_in "Password", with: "root"
    click_button "Sign in"
    expect(page).to have_content("Signed in successfully")
    click_link "Account", exact: true
    expect(page).to have_field("Email", with: "root@example.com")
  end

  around do |example|
    previous_setting = ActionController::Base.allow_forgery_protection
    ActionController::Base.allow_forgery_protection = true
    example.run
  ensure
    ActionController::Base.allow_forgery_protection = previous_setting
  end

  it "supports registration society creation account changes and signing back in" do
    visit root_path
    click_link "Create an account"
    fill_in "Name", with: "Society founder"
    fill_in "Email", with: "founder@example.com"
    fill_in "Password (at least 12 characters)", with: "secure-password"
    fill_in "Confirm password", with: "secure-password"
    click_button "Create account"
    expect(page).to have_content("Your account is ready")

    click_link "Create a society"
    fill_in "Society name", with: "Computer Science Society"
    fill_in "Initial budget in cents", with: "12345"
    click_button "Create society"
    expect(page).to have_content("You are its first officer")
    expect(page).to have_content("123.45")
    expect(page).to have_content("Add a member")

    click_link "Account", exact: true
    fill_in "Name", with: "Updated founder"
    fill_in "Current password", with: "secure-password"
    click_button "Save changes"
    expect(page).to have_content("Account updated")
    expect(page).to have_field("Name", with: "Updated founder")

    click_button "Sign out"
    expect(page).to have_content("Signed out")
    fill_in "Email", with: "founder@example.com"
    fill_in "Password", with: "secure-password"
    click_button "Sign in"
    expect(page).to have_content("Computer Science Society")
  end

  it "lets officers add registered members and manage their roles" do
    officer = User.create!(name: "Officer", email: "officer@example.com", password: "secure-password")
    User.create!(name: "New member", email: "member@example.com", password: "secure-password")
    society = Society.create!(name: "Society")
    society.memberships.create!(user: officer, role: :officer)
    visit new_session_path
    fill_in "Email", with: officer.email
    fill_in "Password", with: "secure-password"
    click_button "Sign in"
    click_link "Society", exact: true
    fill_in "Registered email", with: "member@example.com"
    select "Member", from: "membership_role"
    click_button "Add member"
    expect(page).to have_content("Member added")

    within("tr", text: "New member") do
      select "Officer", from: "Role for New member"
      click_button "Update"
    end
    expect(page).to have_content("Membership role updated")
    expect(society.memberships.find_by!(user: User.find_by!(email: "member@example.com"))).to be_officer
  end
end
