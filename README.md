# Student society expense claims

CSCI3100 course project, **Option C: Student society expense claims**.
This application organizes fictional expense claims and simulated budgets for
student societies. Members submit claims with receipts; officers review them and
manage their society's memberships and budget.

**Course demonstration only. Fictional data only. Not an official CUHK service.
No real payments or reimbursements are processed.**

## Final submission details

| Required item | Current information |
| --- | --- |
| Repository | https://github.com/madonuko/csci3100-proj |
| Group Members | Chan Ho Long, Hoo Man Hei |
| Submitted commit SHA | 2e489656e0cf3e7cc839098ca0d33322de4cf0fe |
| Deployed HTTPS URL | https://boat-daniel-wildlife-prep.trycloudflare.com/ |
| CI run for submitted version | https://github.com/madonuko/csci3100-proj/actions/runs/48804653771 |
| 2–3 minute video | https://mycuhk-my.sharepoint.com/:v:/g/personal/1155236308_link_cuhk_edu_hk/IQCITe2qkhZ_So3-6PIBf9E8AQk2cUBKXrfkwifmTaKla-I?e=O9BDJo&nav=eyJyZWZlcnJhbEluZm8iOnsicmVmZXJyYWxBcHAiOiJTdHJlYW1XZWJBcHAiLCJyZWZlcnJhbFZpZXciOiJTaGFyZURpYWxvZy1MaW5rIiwicmVmZXJyYWxBcHBQbGF0Zm9ybSI6IldlYiIsInJlZmVycmFsTW9kZSI6InZpZXcifX0%3D |


## Implemented features and business rules

- Account registration, sign-in/out, account settings, and password-reset endpoints.
- Society-scoped member and officer roles; no global administrator.
- Society creation, membership/role management, and simulated budget management.
  Every society must retain an officer; memberships with claim history are preserved.
- Members submit receipt-backed claims to their own society.
- Officers approve, reject, or request revisions within their society.
- Submitters edit claims awaiting revisions and resubmit them. Rejected claims
  can be replaced by new claims linked to the original.
- Approval checks the current remaining budget immediately before deducting the
  claim amount. Self-approval, insufficient funds, and repeated approval are blocked.
- Approved claims cannot be edited, rejected, or approved again.
- Claim and receipt access is checked on the server through society membership,
  including direct requests. Claim lists support status and “My claims” filters.
- Amounts are stored as integer cents. `revision_requested` represents a claim
  awaiting revision; successful resubmission returns it to `submitted`.

## Runtime and local setup

Verified local versions:

| Component | Version |
| --- | --- |
| Ruby | 3.3.14 |
| Rails | 8.1.4.1 |
| SQLite library used by the Ruby adapter | 3.54.1 |
| `sqlite3` gem | 2.10.2 |
| Bundler | 4.0.3 |

Use `.ruby-version` and `Gemfile.lock`. Record the deployed versions too if they
differ; the operating system's `sqlite3` command may use a different library.
Install Ruby, Bundler, Git, and the platform libraries needed for native gems
and libvips, then run these commands from the repository root:

```sh
bundle install
bin/rails db:prepare
bin/rails db:seed
bin/rails server
```

Open http://localhost:3000. Development databases and receipts live in `storage/`.
No CUHK systems or real personal/payment data are needed.

Accounts created before password authentication was added require a password
assigned through `bin/rails console` before they can sign in:

```ruby
user = User.find_by!(email: "member@example.com")
user.update!(password: "choose-a-long-unique-password", password_confirmation: "choose-a-long-unique-password")
```

## Seeding and demo accounts

`db:migrate`, `db:prepare`, and `db:seed` ensure a demo account exists with
**username `root`**, **password `root`**. The username is a login alias for
`root@example.com`; it has no global privileges and is not one of the seeded
society officers. Normal accounts sign in by email and require passwords of at
least 12 characters.

`bin/rails db:seed` creates these two independent societies and four accounts:

| Society | Role | Email | Password |
| --- | --- | --- | --- |
| Demo Computer Society | Officer | `computer.officer@example.com` | `demo-password-2026` |
| Demo Computer Society | Member | `computer.member@example.com` | `demo-password-2026` |
| Demo Music Society | Officer | `music.officer@example.com` | `demo-password-2026` |
| Demo Music Society | Member | `music.member@example.com` | `demo-password-2026` |

These are public synthetic demo credentials, not passwords for real accounts.
On a fresh database, each society starts with 1,000.00, has one approved claim
for 50.00, and therefore has **950.00 remaining**. Each contains six receipt-backed
claims: three submitted, one approved, one rejected, and one awaiting revisions.

Seeding never resets existing account passwords. Existing societies with these
demo names are left untouched, preserving edited claims, roles, and budgets.
The table describes fresh setup; passwords/balances may differ after someone edits
the demo. **Do not use `db:seed:replant` on data you want to retain**: it deletes data.

## Demonstration workflow

1. Sign in as `computer.member@example.com`, open **Demo Computer Society →
   Expense claims → New claim**, and submit a description, amount in cents, and
   fictional text/image/PDF receipt.
2. Sign out and sign in as `computer.officer@example.com`. Open **Claims awaiting
   review**, inspect/download the receipt, and request revisions with a note.
3. As the member, edit the claim, optionally add receipts, and **Resubmit**.
4. As the officer, approve it and show the remaining-budget deduction.
5. Reject a different claim; as its submitter, use **Create replacement claim**
   and attach a new receipt. The rejected original remains linked.
6. Show an invalid action using **Officer's own expense** or **Over-budget
   purchase**. A computer-society account cannot access music-society records.

Seeded **Conference supplies**, **Receipt needs clarification**, and **Rejected
duplicate expense** provide starting points without entering new claims.
If creating your own society, its creator becomes its first officer; officers
add existing registered users by email.

## Tests, coverage, and CI

```sh
bundle exec rspec
bundle exec rspec spec/models/expense_claim_spec.rb
bundle exec cucumber
bundle exec ruby script/coverage.rb
bin/rubocop
```

RSpec supplies model, request, and system tests. Cucumber supplies browser-level
acceptance scenarios for core workflows, invalid approvals, permissions,
organization isolation, receipts, validation, and filtering.
Both use the test database with transaction isolation; **run them sequentially**
rather than concurrently against the same SQLite database.

The combined command enables test-environment eager loading, runs both suites,
and merges SimpleCov results. It measures all `app/**/*.rb` files, including
unvisited files. ERB views, JavaScript/CSS, migrations, seeds, tests, configuration,
and dependencies are outside that Ruby application-code metric.
It fails below **80% line coverage**; branch coverage is reported separately.

Latest measured local run:

- **108 RSpec examples and 11 Cucumber scenarios passed.**
- **98.63% line coverage (432/438)**.
- **91.60% branch coverage (109/119)**.

Reproduce results using `bundle exec ruby script/coverage.rb`; later code changes
may alter the numbers. Reports are `coverage/index.html` and
`coverage/summary.json`, intentionally ignored by Git.

[GitHub Actions CI](https://github.com/madonuko/csci3100-proj/actions/workflows/ci.yml)
runs both suites and the coverage gate on pushes to `master`/`main` and pull
requests, and uploads a `coverage` artifact. The exact submitted-version run
must be added to the submission table; local passing tests do not prove remote CI.

## TDD/BDD evidence

The [demo-seeding TDD iteration](docs/tdd-demo-seeding.md) records a specific
story, three failing examples against an empty scaffold, the implementation,
and the passing rerun. It does not claim that all earlier development was test-first.
Executable BDD stories and failure cases are in
[`features/expense_claims.feature`](features/expense_claims.feature).

## Deployment notes (Live Podman + Cloudflare Tunnel / Kamal VPS draft)

**Live demo status:** Currently served via the Podman container setup below behind
a Cloudflare Tunnel at `https://boat-daniel-wildlife-prep.trycloudflare.com/`.
**Kamal VPS draft status:** Planned alternative, not executed against a VPS. For a
permanent cloud VPS deployment, the recommended route is a single Docker-capable
VPS, Kamal, a container registry, and an HTTPS domain (or a managed Docker host
with a persistent disk).
See [the detailed deployment and submission guide](docs/deployment-and-submission.md).

1. Provision the group's chosen VPS, configure SSH access, allow ports 80/443,
   and point the domain's DNS at its public IP.
2. Replace the template values in `config/deploy.yml`: server IP, service/image,
   registry credentials, and HTTPS proxy domain. Use a stable named volume
   mounted at **`/rails/storage`** for all SQLite databases and receipt files.
3. Configure `RAILS_MASTER_KEY` and registry credentials through environment
   variables/password-manager settings referenced by `.kamal/secrets`. Never
   commit their actual values. Use `RAILS_ENV=production` for the hosted demo
   and run Solid Queue, e.g. `SOLID_QUEUE_IN_PUMA=true`.
4. Set the Docker build argument `RUBY_VERSION` to **3.3.14**, matching
   `.ruby-version`; the current Dockerfile default is older. Configure the
   HTTPS proxy and trusted SSL handling as described in the guide.
5. Run the initial deployment and seed the running instance:

   ```sh
   bin/kamal setup
   bin/kamal app exec --reuse "bin/rails db:seed"
   ```

   The image entrypoint prepares the database. Subsequent application releases use:

   ```sh
   bin/kamal deploy
   ```

6. Verify `/up`, both roles/societies, receipts, revision/resubmission, approval,
   budget changes, and an invalid action through the public HTTPS URL.
7. Restart/redeploy with the **same volume**, confirming records and receipts
   survive. Keep the deployment accessible until grading is complete.
8. Replace the pending URL and deployed-version details above with actual results.

A provider with an ephemeral filesystem is not suitable for the current
SQLite/local-receipt design. The commands are a deployment draft; they have not
been executed against a cloud server.

## Run the published demo image with Podman

The image runs Rails in `production` mode. Running it without a runtime secret
can fail with **Missing `secret_key_base` for 'production' environment**.
Generate a persistent secret once, then pass it through an environment file:

```sh
umask 077
if [ ! -f .env.demo ]; then
  printf 'SECRET_KEY_BASE=%s\n' "$(openssl rand -hex 64)" > .env.demo
fi

podman run -d \
  --name society-claims \
  --env-file .env.demo \
  -e SOLID_QUEUE_IN_PUMA=true \
  -p 127.0.0.1:8080:80 \
  -v society_claims_storage:/rails/storage:U \
  ghcr.io/madonuko/csci3100-proj@sha256:51112eebbc37e8c92e682b97be57dae5c0cbfcdba19c08e0c3214beaa373d80f
```

This digest identifies the published image from the initial deployment attempt;
replace it when deploying a newer submitted version. The container entrypoint
prepares the database. After the container starts, seed it and inspect its logs:

```sh
podman exec society-claims bin/rails db:seed
podman logs society-claims
curl http://127.0.0.1:8080/up
```

**Keep `.env.demo` unchanged across restarts and out of Git.** Its filename is
covered by the existing `.env*` ignore rule. Do not use `SECRET_KEY_BASE_DUMMY`
at runtime. If using encrypted Rails credentials, supply the matching
`RAILS_MASTER_KEY` through the environment file or a secret manager as well.

The named volume preserves SQLite databases and receipts; `:U` adjusts its
ownership for the container user when using rootless Podman. Keep that volume
when replacing or restarting the container:

```sh
podman restart society-claims
```

Port 8080 is bound only to localhost for an **HTTPS reverse proxy** on the host.
Configure the proxy's public domain and forwarded HTTPS headers: the application
forces HTTPS and login cookies require it. Plain HTTP may redirect, so
`http://127.0.0.1:8080` is not the public demo URL. `/up` is exempt from the SSL
redirect and can be used for the local health check. Record the actual public
HTTPS URL in the submission table after verifying the deployed workflow.

## Known limitations

- Demonstration-only simulated finances; no real reimbursements or payments.
- Single-instance SQLite and local receipt storage; persistent disk is required.
- Password-reset routes and tests exist, but deployed email requires SMTP and
  the correct mailer host. The current deployment template does not configure it.
- Seeding preserves existing named demo societies rather than resetting a used demo.
- Cucumber covers core acceptance stories; some additional permission and
  business-rule edge cases currently have RSpec coverage only.
- Account changes require the current password and revoke old sessions. Sessions
  expire after two weeks; there is no global admin account/directory.
- The live demo is currently exposed through a Cloudflare quick tunnel
  (`trycloudflare.com`), which must remain running until grading is complete;
  the final-version remote CI result is still pending until the final commit is
  pushed. The app also needs a visible course-demo label before recording; the
  disclaimer above currently covers the README.

## Final submission checklist

- [X] Confirm final member names and any applicable approved shared-baseline record.
- [X] Put a working deployed URL and verified deployed versions in this README.
- [X] Add the visible course-demo/fictional-data/non-official label to the app.
- [X] Commit and push the exact version to be graded; record its SHA.
- [X] Link its successful CI run and reproduce/report coverage for that version.
- [ ] Record a 2–3 minute video of that version: main workflow plus an invalid
      action or access restriction; add an accessible link/upload.
- [X] Confirm TA repository access and submit repository URL, SHA, README, and video
      using the announced channel.
- [ ] Retain the submitted version and accessible deployment/video through grading.

```sh
git status
git rev-parse HEAD
```

Capture the SHA after final changes are committed. Do not present uncommitted
local changes as part of a previously existing commit.

## Disclaimer and Acknowledgements

AI/LLM tools are used for development, documentations and testing.

This project uses the generated Rails application template and the permitted
libraries in `Gemfile`: Rails, RSpec, Cucumber, Capybara, Database Cleaner,
SimpleCov, SQLite, bcrypt, Hotwire, and others listed there.

OpenCode with an OpenAI coding assistant and antigravity was used for implementation, test
generation, debugging, and documentation.
