# README

## Development

```
bin/rails db:prepare
bin/rails server
```

## Accounts and societies

Open the app and create an account with a password of at least 12 characters.
Create a society to become its first officer, or ask an officer to add your
registered email address to an existing society.

Officers can add members, promote or demote officers, and remove memberships
without claim history. Each society must retain at least one officer. There is
no global administrator or public account directory.

Account settings require your current password. Saving changes revokes previous
login sessions and signs the current browser in again. Sessions expire after
two weeks; signing out revokes the current session.

Accounts created before password authentication was added need a password set
through `bin/rails console` before they can sign in:

```ruby
user = User.find_by!(email: "member@example.com")
user.update!(password: "choose-a-long-unique-password", password_confirmation: "choose-a-long-unique-password")
```

Password reset and email verification are not implemented yet.
This is a demonstration app, not a production deployment. Runtime security-scan
flags are intentionally out of scope; password hashing and society-scoped
authorization remain enabled.

## Expense claim demonstration

1. Register a member and an officer account. Create a society with an initial
   budget, then add the member using the officer's membership controls.
2. Sign in as the member, open the society's **Expense claims**, and submit a
   description, an amount in cents, and one or more fictional receipts. A text
   file, image, or PDF can be used for the demo.
3. Sign in as the officer. Open **Claims awaiting review**, download the receipts,
   and approve, reject, or request revisions with a note.
4. For requested revisions, the submitter edits the claim and optionally adds
   receipts, then clicks **Resubmit**. For rejection, use **Create replacement
   claim** and attach new receipts; the original claim remains linked.
5. Approval deducts the amount once from the current budget. Over-budget and
   self-approval attempts fail, and approved claims cannot be edited.

Filter the list by status or **My claims**. Members can see their own society's
claims; only its officers can review them. Receipt downloads require an active
membership in that society, even when the download link is known.

## Testing

```sh
bundle exec rspec
bundle exec rspec spec/models/expense_claim_spec.rb
```

RSpec runs the suite with transactional database isolation. Rails generators
create specs under `spec/`.

This README would normally document whatever steps are necessary to get the
application up and running.

Things you may want to cover:

* Ruby version

* System dependencies

* Configuration

* Database creation

* Database initialization

* How to run the test suite

* Services (job queues, cache servers, search engines, etc.)

* Deployment instructions

* ...
