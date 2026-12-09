# SocietyLedger

CSCI3100 Fall 2026 · Option C, student society expense claims · Solo project by **LIN HAOPENG**.

A member files an expense with a fictional receipt. A society officer can approve it against the available budget or return it with a reason. A returned claim goes through an explicit revision and resubmission step. All amounts are simulated Hong Kong dollars. Use the supplied demonstration accounts and fictional data only.

[Open SocietyLedger](https://societyledger-csci3100.onrender.com) · [Watch or download the narrated demonstration](docs/SocietyLedger-demo.mp4) · [CI for the grading snapshot](https://github.com/zongshi26600/csci3100-societyledger/actions/workflows/ci.yml?query=branch%3Agrading-v1+event%3Apush)

## Try the workflow

All four **synthetic** accounts use the published demo password `SocietyDemo26!`.

| Society | Member | Officer |
| --- | --- | --- |
| Fern Society | `fern.member@example.test` (Rowan) | `fern.officer@example.test` (Alex) |
| Orbit Film Club | `orbit.member@example.test` (Robin) | `orbit.officer@example.test` (Sam) |

1. Sign in as Rowan, select **New claim** and enter a positive amount, a description and a sample receipt. The personal register now shows the submitted expense.
2. Sign in as Alex, open the claim, enter a rejection reason and select **Reject claim**. As Rowan, open the claim, choose **Revise claim**, save a corrected amount, then **Resubmit claim**.
3. As Alex, approve the corrected expense. Compare the available budget before and after. Open the approved claim to see its final debit, or search the register by description and status.
4. As Alex, try approving the seeded **Nursery visit fare**, Alex’s own expense. The page explains the refusal. Switch to the Orbit membership using the workspace selector. Alex has member permissions there. Sam can see the Orbit officer queue and its separate budget.

The first seed leaves HK$ 2,328.00 available in Fern and HK$ 1,782.00 in Orbit after one sample approval in each society. Returning users may see different balances because the service retains decisions.

## Run locally

Use Ruby **3.4.8**, Bundler **2.6.9**, Rails **8.1.4.1** and PostgreSQL **16** (tested on **16.16**). The lockfile includes Linux x86-64 and Windows x64. On Linux, install a C build toolchain and the Ruby build prerequisites. On Windows, use RubyInstaller **with Devkit**. From a checkout of this repository:

```sh
gem install bundler -v 2.6.9
bundle install
```

Start a local PostgreSQL server and use a database role allowed to create the two development/test databases. For example, with Docker:

```sh
docker run --name societyledger-pg -d -p 127.0.0.1:5432:5432 \
  -e POSTGRES_USER=ledger -e POSTGRES_PASSWORD=local-demo-only postgres:16.16
export PGHOST=127.0.0.1 PGPORT=5432 PGUSER=ledger PGPASSWORD=local-demo-only
```

In PowerShell, put the Docker command on one line and set the same four variables with `$env:PGHOST = '127.0.0.1'`, `$env:PGPORT = '5432'`, `$env:PGUSER = 'ledger'`, and `$env:PGPASSWORD = 'local-demo-only'`. With an existing PostgreSQL installation, substitute its connection settings. Wait for PostgreSQL to accept connections before proceeding.

```sh
bundle exec ruby bin/rails db:create db:migrate db:seed
bundle exec ruby bin/rails server
```

Open [the local application](http://localhost:3000). Re-running `db:seed` preserves revised descriptions, review decisions and balances. To resume the same Docker database after a restart, run `docker start societyledger-pg`.

## Permissions and accounting

- Each membership links one user to one society and role. Every claim belongs to its claimant’s membership. The server finds each requested claim or receipt through the active membership’s visible records. Only memberships owned by the signed-in user appear in the workspace switcher.
- Submitted claims can be approved or rejected. Rejection needs a reason. The owner alone may revise a rejected claim and resubmit the revision. Approved claims are final. Members can review their own submission history. Only officers can review a society queue or see its budget.
- Amounts are stored as integer cents. Approval locks the society budget row, locks and reloads the claim, then checks its current state and the available balance. The balance update, unique per-claim debit and status change commit together. Competing requests acquire locks in the same order.
- The sample receipt library contains three fictional categories. A private receipt view displays the category, claim reference, description and recorded amount. The service accepts only built-in receipt samples.

## Tests and development evidence

With the same PostgreSQL settings, run the full check in a fresh checkout:

```sh
bundle exec ruby bin/check
```

The command prepares `society_ledger_test`, runs RSpec and Cucumber, merges their separate SimpleCov results and enforces an **80% line coverage** threshold. Use a dedicated test database. Leave `DATABASE_URL` unset for local tests so Active Record uses the named test database. To rerun the individual suites after preparation, use `bundle exec rspec` and `bundle exec cucumber`.

| Check | Measured result |
| --- | --- |
| RSpec model and HTTP request examples | 16 passed |
| Cucumber acceptance scenarios | 3 passed, 29 steps |
| Combined Ruby application line coverage | 160 of 160 lines (100.00%) |

The coverage denominator includes all Ruby files under `app/models`, `app/controllers` and `app/helpers`. Templates, configuration, seeds and tests are outside the percentage. The acceptance tests follow rendered forms and links. Two PostgreSQL concurrency tests use independent database connections and synchronize competing reviewers. They cover retries on one claim and two claims competing for the same budget. Request tests cover direct access to other users’ records and receipts, disallowed state changes, privilege changes across societies, and search/filter behavior.

Open `coverage/combined/index.html` for the local line report. GitHub Actions runs the same command on Linux against PostgreSQL for pushes and pull requests and uploads the combined report. [Verified Linux run for the application and tests](https://github.com/zongshi26600/csci3100-societyledger/actions/runs/48427485897).

**One TDD iteration.** The officer story requires a clear refusal if an expense exceeds the remaining budget. A failing example attempted a HK$ 100.01 approval against HK$ 100.00 and expected a domain error, a submitted claim, the original balance and no debit. The first implementation raised a generic balance validation error. Adding an explicit funds check inside the locked transaction made the example pass. Transactional rejection, rollback and competing approval cases now run alongside it. [Failing revision](https://github.com/zongshi26600/csci3100-societyledger/commit/0646448) · [Budget guard and acceptance implementation](https://github.com/zongshi26600/csci3100-societyledger/commit/5ec8937) · [Executable user stories](features/expense_claims.feature).

## Cloud deployment

The course demo uses a free Render web service and a separate PostgreSQL 16 instance in Singapore. [Public sign-in page](https://societyledger-csci3100.onrender.com/login) · [Health check](https://societyledger-csci3100.onrender.com/up).

[Deploy the Render Blueprint](https://render.com/deploy?repo=https://github.com/zongshi26600/csci3100-societyledger). The checked-in [Blueprint](render.yaml) provisions a free Ruby web service and a private-network PostgreSQL instance. It generates `SECRET_KEY_BASE`, injects `DATABASE_URL`, migrates and idempotently seeds at startup, and listens on the assigned `PORT`. On another Rails host, supply those secrets, set `RAILS_ENV=production`, terminate HTTPS at the proxy, and use the same build and start commands. Confirm that the public sign-in page, both societies and the health endpoint work after deployment.

Render free web services sleep after inactivity. Its free PostgreSQL instances expire 30 days after creation. The database must remain available through grading. [Render free-service limits](https://render.com/docs/free).

## Scope and acknowledgements

This is a course demonstration. The four published accounts share a mutable dataset. New user registration, recovery, uploads, transfers of money and university integrations are outside the scope.

OpenAI ChatGPT/Codex assisted with proposal planning, acceptance criteria, implementation, test design, debugging, CI, documentation and assembling the video. The video uses pages captured during an actual Rails/Capybara workflow, with captions and synthetic English narration. The application uses Rails, Active Record, PostgreSQL, Puma, bcrypt, RSpec, Cucumber, Capybara and SimpleCov under their respective licences. GitHub Actions uses the public checkout, Ruby setup and artifact upload actions. The workflow, interface, sample records and project-specific tests were authored for this project. The solo student is responsible for verifying the submission.
