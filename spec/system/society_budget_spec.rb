require "rails_helper"

RSpec.describe "Society editing and budget management", type: :system do
  before { driven_by(:rack_test) }

  around do |example|
    previous_setting = ActionController::Base.allow_forgery_protection
    ActionController::Base.allow_forgery_protection = true
    example.run
  ensure
    ActionController::Base.allow_forgery_protection = previous_setting
  end

  it "lets an officer rename a society and adjust its budget" do
    officer = User.create!(name: "Officer", email: "officer@example.com", password: "secure-password")
    society = Society.create!(name: "Drama Club", remaining_budget_cents: 10_000)
    society.memberships.create!(user: officer, role: :officer)

    visit new_session_path
    fill_in "Email", with: officer.email
    fill_in "Password", with: "secure-password"
    click_button "Sign in"

    click_link "Drama Club", exact: true
    expect(page).to have_content("100.00")

    select "Add funds", from: "Adjustment type"
    fill_in "Amount in cents", with: "2500"
    click_button "Adjust budget"
    expect(page).to have_content("Budget updated")
    expect(page).to have_content("125.00")

    select "Deduct funds", from: "Adjustment type"
    fill_in "Amount in cents", with: "500"
    click_button "Adjust budget"
    expect(page).to have_content("120.00")

    click_link "Edit society"
    fill_in "Society name", with: "Theatre Society"
    fill_in "Remaining budget in cents", with: "20000"
    click_button "Save changes"

    expect(page).to have_content("Society updated")
    expect(page).to have_content("Theatre Society")
    expect(page).to have_content("200.00")
  end
end
