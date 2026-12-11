# TDD iteration: reproducible demonstration data

## Story and acceptance criteria

As a demonstrator, I want two isolated societies with member/officer accounts
and fictional claims, so that the core workflow and invalid actions can be shown
without entering all the data manually.

- Both societies have one member and one officer and six receipt-backed claims.
- Each starts with 100,000 cents; one approval deducts 5,000 cents exactly once.
- Re-running setup does not reset passwords, budgets, roles, or edited claims.
- Existing account credentials are preserved when creating a new demo society.

## Red

The examples in `spec/db/demo_data_spec.rb` were written first. `DemoData.load!`
was initially an empty scaffold. Running:

```sh
bundle exec rspec spec/db/demo_data_spec.rb
```

produced **3 examples, 3 failures**:

- Expected two new societies and twelve new claims; both counts changed by zero.
- The society required for the repeat-seeding example could not be found.
- The existing officer had zero officer memberships instead of one.

These were actual local failures, not a claim that the earlier application was
entirely developed test-first.

## Green and refinement

`db/demo_data.rb` was implemented to create the two named societies transactionally,
reuse existing accounts without updating their credentials, and attach synthetic
receipts. Approved, rejected, and revision-requested examples use the existing
claim workflow methods rather than assigning statuses directly.

Existing named demo societies are skipped entirely. The repeat-seeding example
changes a password, budget, membership role, and claim description before rerunning
setup, then checks that those changes and all record counts are preserved.

The focused command subsequently produced **3 examples, 0 failures**.

## BDD and regression evidence

`features/expense_claims.feature` connects the product stories to executable
Cucumber scenarios, including direct-request permission failures and the two
organizations' separation. Step definitions exercise the Rails pages through
Capybara's RackTest driver, with CSRF protection enabled.

```sh
bundle exec cucumber
bundle exec ruby script/coverage.rb
```

The local combined run passed 108 RSpec examples and 11 Cucumber scenarios.
For submission evidence, link the actual GitHub Actions run for the exact
submitted commit after pushing it; no remote run is claimed by this document.
