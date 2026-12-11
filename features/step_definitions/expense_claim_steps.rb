Given("the two demonstration societies have been seeded") do
  DemoData.load!
end

Given("the current claim is {string} in the {string} society") do |description, society_key|
  @society = Society.find_by!(name: DemoData::SOCIETIES.fetch(society_key))
  @claim = @society.expense_claims.find_by!(description: description)
end

Given("I am signed in as the {string} society's {string}") do |society_key, role|
  step "I sign in as the \"#{society_key}\" society's \"#{role}\""
end

When("I sign in as the {string} society's {string}") do |society_key, role|
  @signed_in_society = Society.find_by!(name: DemoData::SOCIETIES.fetch(society_key))
  visit new_session_path
  fill_in "Email or username", with: "#{society_key}.#{role}@example.com"
  fill_in "Password", with: DemoData::PASSWORD
  click_button "Sign in"
  expect(page).to have_content("Signed in successfully")
  @authenticity_token = find('meta[name="csrf-token"]', visible: false)["content"]
end

When("I sign out") do
  visit root_path
  click_button "Sign out"
end

When("I submit a claim for {string} costing {int} cents with a receipt") do |description, amount|
  @society = @signed_in_society
  visit new_society_expense_claim_path(@society)
  fill_in "Description", with: description
  fill_in "Amount (cents)", with: amount
  attach_file "Receipts", Rails.root.join("features/fixtures/receipt.txt")
  click_button "Submit claim"
  @claim = @society.expense_claims.find_by!(description: description)
end

Then("I should see {string}") do |text|
  expect(page).to have_content(text)
end

Then("I should not see {string}") do |text|
  expect(page).not_to have_content(text)
end

Then("the current claim should have status {string}") do |status|
  expect(@claim.reload.status).to eq(status)
end

Then("I can download its fictional receipt") do
  click_link "receipt.txt"
  expect(page.body).to eq(File.read(Rails.root.join("features/fixtures/receipt.txt")))
end

When("I request revisions with the note {string}") do |note|
  visit society_expense_claim_path(@society, @claim)
  fill_in "Revision note (optional)", with: note
  click_button "Request revisions"
end

When("I edit the claim to cost {int} cents and resubmit it") do |amount|
  visit society_expense_claim_path(@society, @claim)
  click_link "Edit claim"
  fill_in "Amount (cents)", with: amount
  click_button "Save changes"
  click_button "Resubmit"
end

When("I approve the current claim") do
  visit society_expense_claim_path(@society, @claim)
  click_button "Approve claim"
end

Then("the {string} society's remaining budget should be {int} cents") do |society_key, amount|
  expect(Society.find_by!(name: DemoData::SOCIETIES.fetch(society_key)).remaining_budget_cents).to eq(amount)
end

When("I reject the current claim with the note {string}") do |note|
  visit society_expense_claim_path(@society, @claim)
  fill_in "Rejection reason (optional)", with: note
  click_button "Reject claim"
end

When("I submit a replacement for the rejected claim") do
  @original_claim = @claim
  visit society_expense_claim_path(@society, @claim)
  click_link "Create replacement claim"
  attach_file "Receipts", Rails.root.join("features/fixtures/receipt.txt")
  click_button "Submit claim"
  @claim = @original_claim.replacement_claims.sole
end

Then("it should reference the original rejected claim") do
  expect(@claim.original_claim).to eq(@original_claim)
  expect(@original_claim.reload).to be_rejected
end

When("I attempt to approve the current claim directly") do
  page.driver.submit :post, society_expense_claim_approval_path(@society, @claim),
    { authenticity_token: @authenticity_token }
end

When("I attempt to edit the approved claim directly") do
  page.driver.submit :patch, society_expense_claim_path(@society, @claim),
    { authenticity_token: @authenticity_token, expense_claim: { amount_cents: 1, description: "Forbidden edit" } }
end

Then("its amount should still be {int} cents") do |amount|
  expect(@claim.reload.amount_cents).to eq(amount)
end

Then("access should be denied") do
  expect(page.status_code).to eq(404)
end

When("I visit the current claim") do
  visit society_expense_claim_path(@society, @claim)
end

When("I visit its receipt directly") do
  visit society_expense_claim_receipt_path(@society, @claim, @claim.receipts.first)
end

When("I filter the claims by {string}") do |status|
  visit society_expense_claims_path(@signed_in_society)
  select status, from: "Status"
  click_button "Filter claims"
end

When("I submit a claim without a receipt and with a zero amount") do
  @claim_count = ExpenseClaim.count
  visit new_society_expense_claim_path(@signed_in_society)
  fill_in "Description", with: "Invalid demonstration claim"
  fill_in "Amount (cents)", with: 0
  click_button "Submit claim"
end

Then("no additional claim should be saved") do
  expect(ExpenseClaim.count).to eq(@claim_count)
end
