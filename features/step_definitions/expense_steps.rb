Given("the demo societies have been seeded") do
  Rails.application.load_seed
  @fern = Society.find_by!(name: "Fern Society")
  @opening = @fern.balance_cents
end

When("I sign in as {string}") do |name|
  Capybara.reset_sessions!
  visit "/login"
  fill_in "Email address", with: "#{name}@example.test"
  fill_in "Password", with: "SocietyDemo26!"
  click_button "Sign in"
end

When("I submit {string} for {string} with the print receipt") do |description, amount|
  click_link "+ New claim"
  fill_in "Expense description", with: description
  fill_in "Amount (HKD)", with: amount
  select "Print studio — Flyers, signs and paper goods", from: "Sample receipt"
  click_button "Submit claim"
end

Then("I see the claim status {string}") { |status| expect(page).to have_css(".status", exact_text: status) }
Then("I see {string}") { |text| expect(page).to have_text(text) }
When("I open the claim {string}") { |description| click_link description }
When("I reject it with {string}") do |reason|
  fill_in "Rejection reason", with: reason
  click_button "Reject claim"
end
When("I revise the amount to {string}") do |amount|
  click_link "Revise claim"
  fill_in "Amount (HKD)", with: amount
  click_button "Save revision"
end
When("I approve it") { click_button "Approve claim" }
When("I resubmit the claim") { click_button "Resubmit claim" }
Then("Fern Society has spent exactly {string} more") do |amount|
  expect(@opening - @fern.reload.balance_cents).to eq((BigDecimal(amount) * 100).to_i)
end
When("I request the Fern poster receipt directly") do
  claim = @fern.claims.find_by!(seed_key: "fern-posters")
  visit Rails.application.routes.url_helpers.receipt_claim_path(claim)
end
Then("the response is not found") { expect(page.status_code).to eq(404) }
