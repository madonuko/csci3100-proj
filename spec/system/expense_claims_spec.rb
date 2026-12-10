require "rails_helper"

RSpec.describe "Expense claim pages", type: :system do
  before { driven_by(:rack_test) }

  around do |example|
    previous_setting = ActionController::Base.allow_forgery_protection
    ActionController::Base.allow_forgery_protection = true
    example.run
  ensure
    ActionController::Base.allow_forgery_protection = previous_setting
  end

  let(:member) { User.create!(email: "member@example.com", name: "Member", password: "secure-password") }
  let(:officer) { User.create!(email: "officer@example.com", name: "Officer", password: "secure-password") }
  let(:society) { Society.create!(name: "Computer Society", remaining_budget_cents: 10_000) }
  let!(:member_membership) { society.memberships.create!(user: member, role: :member) }
  let!(:officer_membership) { society.memberships.create!(user: officer, role: :officer) }

  it "supports submitting, requesting revisions with a note, editing, resubmitting, and approving" do
    sign_in_via_form(member)
    visit society_expense_claims_path(society)
    click_link "New claim"

    fill_in "Description", with: "Workshop snacks"
    fill_in "Amount (cents)", with: "1500"
    attach_file "Receipts", Rails.root.join("spec/fixtures/files/receipt.txt").to_s
    click_button "Submit claim"

    expect(page).to have_content("Expense claim submitted.")
    expect(page).to have_content("15.00")

    claim = ExpenseClaim.last
    click_link "receipt.txt"
    expect(page.body).to eq(File.read(Rails.root.join("spec/fixtures/files/receipt.txt")))
    visit society_expense_claim_path(society, claim)
    click_button "Sign out"

    sign_in_via_form(officer)
    visit society_expense_claim_path(society, claim)
    fill_in "Revision note (optional)", with: "Include itemized receipt"
    click_button "Request revisions"

    expect(page).to have_content("Revision requested.")
    expect(page).to have_content("Include itemized receipt")
    click_button "Sign out"

    sign_in_via_form(member)
    visit society_expense_claim_path(society, claim)
    click_link "Edit claim"
    expect(page).to have_content("Current receipts: receipt.txt")
    fill_in "Amount (cents)", with: "2000"
    click_button "Save changes"
    expect(page).to have_content("Claim updated.")
    click_button "Resubmit"
    expect(page).to have_content("Claim resubmitted.")
    click_button "Sign out"

    sign_in_via_form(officer)
    visit society_expense_claim_path(society, claim)
    click_button "Approve claim"
    expect(page).to have_content("Claim approved.")
    expect(page).to have_content("Reviewed by: Officer")
    expect(page).to have_content("Remaining society budget: 80.00")
    expect(page).not_to have_button("Approve claim")
  end

  it "supports rejecting with a reason and creating a linked replacement claim, and hides self-approval" do
    own_claim = build_claim(submitter: officer_membership, description: "Officer expenses")
    member_claim = build_claim(submitter: member_membership, description: "Member expenses")

    sign_in_via_form(officer)
    visit society_expense_claim_path(society, own_claim)
    expect(page).to have_content("You cannot approve your own claim.")
    expect(page).not_to have_button("Approve claim")

    visit society_expense_claim_path(society, member_claim)
    fill_in "Rejection reason (optional)", with: "Duplicate receipt"
    click_button "Reject claim"
    expect(page).to have_content("Claim rejected.")
    expect(page).to have_content("Duplicate receipt")
    click_button "Sign out"

    sign_in_via_form(member)
    visit society_expense_claim_path(society, member_claim)
    click_link "Create replacement claim"
    expect(page).to have_content("Replacement for rejected claim ##{member_claim.id}.")
    attach_file "Receipts", Rails.root.join("spec/fixtures/files/receipt.txt").to_s
    click_button "Submit claim"

    expect(page).to have_content("Expense claim submitted.")
    expect(page).to have_content("Replaces: Claim ##{member_claim.id}")
  end

  def sign_in_via_form(user)
    visit new_session_path
    fill_in "Email", with: user.email
    fill_in "Password", with: "secure-password"
    click_button "Sign in"
  end

  def build_claim(submitter:, description:)
    claim = society.expense_claims.new(submitter: submitter, description: description, amount_cents: 1_200)
    claim.receipts.attach(io: StringIO.new("Receipt"), filename: "receipt.txt", content_type: "text/plain")
    claim.save!
    claim
  end
end
