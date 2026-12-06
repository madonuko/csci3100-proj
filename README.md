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
Production requires HTTPS. Before deploying, upgrade the repository's Ruby
3.3.8 runtime to a patched release; the security scanner currently requires
Ruby 3.3.14 or later for CVE-2026-132825.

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
