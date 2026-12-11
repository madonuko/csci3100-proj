# Step 4: cloud deployment and submission documentation

This is a checklist, not a claim that deployment or submission is complete.

## 1. Choose a hosting approach

The recommended draft is **one cloud VPS with Kamal and GHCR**, using the
existing Rails Docker image and persistent storage. A real server/domain/registry
owner must be selected by the group; the placeholders below are not a deployed URL.

Use one cloud instance or managed Docker service with **persistent disk storage**.
The current app uses SQLite and local Active Storage receipts, so a service whose
filesystem disappears on restart is unsuitable without additional database and
storage work. A single-instance deployment is sufficient for this course demo.

Two practical choices:

- **Cloud VPS with Kamal:** use the existing `Dockerfile` and `config/deploy.yml`,
  with your own server, registry, domain, and persistent volume.
- **Managed Docker host:** use the same image, attach persistent storage at
  `/rails/storage`, configure its environment and HTTPS endpoint, and use its
  shell/console to seed the running database.

Choosing a provider and provisioning a paid instance requires the group's decision.
No cloud service has been provisioned or deployment verified by this work.

Rails' `production` environment is the appropriate hosted runtime mode even
though the application itself is only a course demonstration.

## 2. Prepare the image and environment

- Record the actual Ruby version from `.ruby-version` and Rails/database versions
  from the installed bundle. Build with the matching Ruby version; the Dockerfile's
  default is currently older than `.ruby-version`.
- Configure `RAILS_ENV=production` and supply `RAILS_MASTER_KEY` using the hosting
  provider's secret settings, not a committed file or literal README value.
- Use one application instance and persist **all of `/rails/storage`**. This
  contains the primary, cache, queue, and cable databases and local receipt files.
- Run the queue worker, or set `SOLID_QUEUE_IN_PUMA=true` as in the Kamal template.
- Terminate HTTPS at the provider/proxy. The application forces SSL and uses
  secure login cookies; ensure proxy headers are correct. If necessary, configure
  `assume_ssl` for the trusted HTTPS-terminating proxy.
- Set the health check to `/up`.
- If demonstrating password-reset email, configure SMTP and replace the mailer's
  placeholder host with the deployed domain. Otherwise document that outgoing
  email is not configured; email verification is not a project requirement.

Example image build from the project root:

```sh
docker build --build-arg RUBY_VERSION="$(cat .ruby-version)" -t society-claims .
```

The existing Docker entrypoint runs database preparation before starting Rails.
Make sure subsequent seed commands use that running instance's persistent volume,
not a separate ephemeral container.

For Kamal, replace the template service/image names, `192.168.0.1` server,
localhost registry, and commented proxy domain with your own values. Supply
registry credentials through local/environment secret configuration.

Example replacement `config/deploy.yml` (replace every angle-bracket placeholder
before running any deployment command):

```yaml
service: society_claims
image: <GITHUB_USERNAME>/society-claims
servers:
  web:
    - <PUBLIC_SERVER_IP>
proxy:
  ssl: true
  host: <YOUR_DOMAIN>
registry:
  server: ghcr.io
  username: <GITHUB_USERNAME>
  password:
    - KAMAL_REGISTRY_PASSWORD
env:
  secret:
    - RAILS_MASTER_KEY
  clear:
    SOLID_QUEUE_IN_PUMA: true
volumes:
  - "society_claims_storage:/rails/storage"
asset_path: /rails/public/assets
builder:
  arch: amd64
  args:
    RUBY_VERSION: "3.3.14"
```

Use an image/registry owner the group controls and a registry token with the
required package permissions. Ensure SSH works, ports 80/443 are reachable,
and the domain's DNS points at the server before enabling the TLS proxy.
For a non-amd64 server, choose a matching build architecture.

For this trusted HTTPS-terminating Kamal proxy, enable
`config.assume_ssl = true` in `config/environments/production.rb`; `force_ssl`
is already enabled. Do not use that assumption for a publicly exposed plain-HTTP app.

The current `.kamal/secrets` reads `config/master.key`. Either keep the matching
key available locally outside Git, or replace the assignments with environment
references supplied by the group's secret manager:

```sh
RAILS_MASTER_KEY=$RAILS_MASTER_KEY
KAMAL_REGISTRY_PASSWORD=$KAMAL_REGISTRY_PASSWORD
```

Those are variable references, not credentials. Never replace them with real
passwords/tokens in a tracked file or this README. Rails' runtime production mode
does not turn this fictional course demo into a real reimbursement service.

Then use:

```sh
bin/kamal setup
bin/kamal app exec --reuse "bin/rails db:seed"
```

For later releases:

```sh
bin/kamal deploy
```

Keep the same service/storage-volume identity between releases. Do not remove
the volume or change to an ephemeral disk when updating the application.
If a deployment fails, inspect its logs and configuration rather than deleting
the database to retry.

For a managed Docker host, run this in its application shell:

```sh
bin/rails db:prepare
bin/rails db:seed
```

Do not use `db:seed:replant` to prepare an existing deployment: it deletes data.

## 3. Verify the deployed demo

Before recording the video:

1. Open the public HTTPS URL and confirm sign-in works.
2. Add a visible label: **CSCI3100 course demonstration — fictional data only —
   not an official CUHK service**. The README already states this, but the app
   layout still needs the visible label.
3. Confirm both named demo societies and all four role-specific accounts exist.
4. Submit a member claim, download its receipt as an officer, request revisions,
   edit/resubmit, and approve it. Verify the current budget deduction.
5. Demonstrate one invalid approval and one cross-society access denial.
6. Restart/redeploy without replacing the storage volume. Confirm accounts,
   budgets, claims, and receipts survive.
7. Confirm that rerunning `db:seed` preserves the changed budget and claims.
8. Keep the URL and submission links accessible until grading is complete.

## 4. Complete the README with real facts

Add these before final submission:

| Item | What to provide |
| --- | --- |
| Final group membership | Final members' names; keep student IDs out of the public repository. |
| Topic and features | Student society expense claims; list implemented stories/rules. |
| Versions | Exact Ruby, Rails, and SQLite versions used for the submitted deployment. |
| Setup and tests | Install dependencies, database preparation/seeding, run, RSpec, Cucumber, and combined coverage commands. |
| Deployment | The actual public URL and hosting approach; do not leave a template URL. |
| Demo accounts | Both roles for both societies; identify credentials as synthetic/public. |
| Known limitations | Demo-only behavior, single-instance SQLite/local storage, any unconfigured email delivery, and any actual unresolved defects. |
| Coverage | Measurement scope, current percentages, reproduction command, and HTML/CI artifact location. |
| CI evidence | Link the successful run for the exact submitted commit, not only the workflow list. |
| TDD/BDD evidence | Link the seed iteration and executable Cucumber scenarios; do not invent development history. |
| Acknowledgements | Rails template/libraries, reused tutorials or code actually used, AI tools and their main forms of assistance. |
| Shared baseline | Only if the group changed: identify and acknowledge the approved common baseline and subsequent independent work. |

The README now includes local runtime versions, demo accounts, setup/test commands,
features, limitations, coverage, acknowledgements, a deployment draft, and a
pending-submission table. Confirm final membership, perform the deployment,
verify its runtime versions, and fill in the real URL, submitted SHA, exact CI-run
link, and video link before submission.

## 5. Freeze the version and prepare the video

After the implementation and documentation are final:

```sh
git status
git rev-parse HEAD
```

Commit and push the chosen version yourself, wait for its CI results, and record
the exact commit SHA in the submission. Confirm TAs can access the repository.
Do not claim uncommitted local changes are part of the submitted commit.

Suggested 2–3 minute video:

- **0:00–0:20:** topic, fictional-data/course-demo label, and two societies.
- **0:20–1:00:** member submission with a receipt.
- **1:00–1:50:** officer revision request, member edit/resubmission, approval,
  and the budget change.
- **1:50–2:30:** invalid self/over-budget approval or cross-society access denial.
- **2:30–3:00:** tests/coverage and the repository/version being submitted.

Use the submitted version and an accessible video link or the announced upload
channel. Follow the course platform's current submission instructions and deadline.
