# Rails Mermaid ERD Developer Documentation

## Project Overview
Rails Mermaid ERD is a Ruby gem that generates Mermaid format ER diagrams from Ruby on Rails applications. The generated ERD can be copied in Markdown format for easy sharing on GitHub and can also be saved as images.

## Technology Stack
### Backend
- Ruby on Rails (`rails-mermaid_erd.gemspec` declares `>= 5.2`; CI matrix covers 5.2 / 6.0 / 6.1 / 7.0 / 7.1 / 7.2 / 8.0 / 8.1)
- Ruby (no `required_ruby_version` in the gemspec; CI matrix floor is 2.7 and exercises 2.7 / 3.0 / 3.1 / 3.2 / 3.3 / 3.4 / 4.0 where each Rails supports it)
- PostgreSQL 14 (Test database)

### Frontend
- Vue.js 3.5.44 (production build, vendored at `lib/templates/vendor/vue.global.prod.min.js`)
- Mermaid.js 11.17.2 (ERD generation, vendored at `lib/templates/vendor/mermaid.min.js`)
- TailwindCSS 4.3.3, built with the official CLI into a static stylesheet (checked in at `lib/templates/vendor/tailwind.css`; inputs in `script/tailwind/`)
  - Forms plugin 0.5.11
  - Typography plugin 0.5.20

The two JS bundles and the stylesheet are inlined into the generated HTML at render time, so the output has no runtime CDN dependency. Do not use the Tailwind Play CDN script (`cdn.tailwindcss.com`): it is a development-only build with no licence that allows redistributing it. After changing a class in `lib/templates/index.html.erb`, rebuild the stylesheet (see `lib/templates/vendor/README.md`). That file also has the refresh procedure for the JS bundles and `CHECKSUMS.txt` for SHA-256 verification.

### Development Environment
- Docker/Docker Compose V2
- Alpine Linux (Base container image)

## Development Environment Setup

### Prerequisites
- Docker
- Docker Compose V2

### Setup Instructions

1. Clone the repository
```bash
git clone https://github.com/koedame/rails-mermaid_erd.git
cd rails-mermaid_erd
```

2. Build and start the Docker environment
```bash
docker compose up -d
```

Note: The initial build may take several minutes as it needs to install system dependencies in the Alpine Linux container.

3. Install the gems (the image does not include them)
```bash
docker compose exec devcontainer bundle install
```

4. Setup the test database
```bash
# Load schema.rb into the test database for the dummy application
docker compose exec -w /workspace/spec/dummy devcontainer bundle exec rails db:setup RAILS_ENV=test
```

`db:setup` runs `db:schema:load`, which matches what `.github/workflows/run-test.yml` does in CI.

5. Run tests to verify the setup
```bash
docker compose exec devcontainer bundle exec rspec
```

If all tests pass and you see a coverage report, your development environment is ready.

## Project Structure
- `/lib`: Main gem code
  - `/lib/rails-mermaid_erd`: Core gem implementation
  - `/lib/rails-mermaid_erd/version.rb`: Gem version definition
- `/spec`: Test files
  - `/spec/dummy`: Test Rails application with sample models
    - Contains User, Post, Comment, and other models for testing
- `/docs`: Documentation
- `/.github`: GitHub Actions configuration

## Dependencies
### Production
- rails (>= 5.2)

### Development
- ferrum (Drives headless Chrome for the viewer layout specs)
- pg (PostgreSQL client)
- rspec-rails (Testing framework)
- simplecov (Code coverage)
- standard (Code style)
- tzinfo-data (Timezone data)

## Docker Configuration
The project includes Docker files for **local development only** (CI runs natively on GitHub Actions with `ruby/setup-ruby`):
- `compose.yml`: Main development environment configuration
  - `devcontainer`: Ruby development environment (Alpine Linux based, pinned to the Ruby version declared in `Dockerfile`)
  - `db`: PostgreSQL 14 database for testing
- `Dockerfile`: Development container definition

### Database Configuration
The test database is configured with the following credentials:
- Host: `db`
- User: `test`
- Password: `test`
- Database: `dummy_test` (for the dummy Rails application)

### Environment Variables
The following environment variables are automatically set in the development container:
- `POSTGRES_HOST`: db
- `POSTGRES_USER`: test
- `POSTGRES_PASSWORD`: test
- `RAILS_ENV`: test

### Common Docker Commands
```bash
# Start the development environment
docker compose up -d

# View logs
docker compose logs -f

# Stop the environment
docker compose down

# Rebuild containers
docker compose build --no-cache

# Run tests in container
docker compose exec devcontainer bundle exec rspec

# Access container shell
docker compose exec devcontainer sh
```

## Development Workflow
1. Make changes to the gem code in `/lib`
2. Write tests in `/spec`
3. Run tests to verify changes
4. Update documentation if necessary

### Testing
The gem includes a dummy Rails application in `/spec/dummy` for testing purposes. This application includes several models (User, Post, Comment, etc.) to test the ERD generation functionality.

To run the tests:
```bash
docker compose exec devcontainer bundle exec rspec
```

`spec/rails-mermaid_erd/viewer_layout_spec.rb` renders the generated viewer in headless Chrome and measures its layout, so running the suite needs Chrome or Chromium. The development container ships Chromium, and GitHub Actions runners have Chrome preinstalled.

The test suite includes coverage reporting via SimpleCov. The coverage report will be generated in the `/coverage` directory.

## License
This project is released under the MIT License; the text, with the copyright holder's name, is in `LICENSE`, which is the license file the gem ships.

The gem and every generated `index.html` also carry the notices of what is bundled in them (Mermaid, Vue, Tailwind CSS, Heroicons and their dependencies): `lib/templates/vendor/LICENSES.md` in the gem, and the same text in a comment at the top of the HTML. It is generated; after changing a bundled file run `node script/licenses/generate.mjs` (see `lib/templates/vendor/README.md`).

The logo (`lib/assets/logo.svg`, also used as the favicon of the generated HTML) was drawn by the project author and is covered by the same MIT License as the gem. It is not derived from any third-party artwork or template.

## Contributing

The `develop` branch is the default integration branch; `main` only ever moves on release. All feature work targets `develop`.

### Branch naming
Pick the prefix that matches the change:

| Purpose     | Pattern                | Example                                                                           |
| ----------- | ---------------------- | --------------------------------------------------------------------------------- |
| New feature | `feature/<kebab-case>` | `feature/improve-erd-viewer-operation`                                            |
| Release     | `release/vX.Y.Z`       | `release/v0.6.0`                                                                  |
| Dependabot  | (auto-generated)       | `dependabot/bundler/rails-8.0.1`, `dependabot/bundler/bundler-minor-patch-<hash>` |

Outside contributors occasionally use bare slugs (e.g. `typo`, `readme-require-false`); maintainers keep the `feature/` prefix.

### Commit messages
- **English, imperative mood, single subject line.** No body unless truly needed.
- **No Conventional Commits prefix** (`feat:`, `fix:`, …) — the history doesn't use them. The one `docs:` example in `git log` is the exception, not the rule.
- Examples drawn from merged history:
  - `Add zoom and drag mouse controls`
  - `Migrate to Docker Compose V2` (PR title) → underlying commits `Rename compose files for Docker Compose V2`, `Update GitHub Actions workflows for Docker Compose V2`, `Add development documentation`, `Remove .devcontainer`
  - `Fix a typo`
  - `Avoid unnecessary loading on Rails boot`
  - `Add control hints`
- Version-bump commits use the bare subject `vX.Y.Z` (e.g. `v0.6.0`). They are written by hand after `bundle exec bump <level> --no-commit` so the bump can be grouped with the regenerated `docs/example.html` — see `RELEASE.md`.

### Pull requests
- **Title**: same imperative-English convention as commits. The PR title is what reviewers and changelog readers see, so make it specific (`Add zoom and drag mouse controls`, not `Update viewer`).
- **Base branch**: `develop` for everything except the release `→ main` PR (see `RELEASE.md`).
- **Body**: small PRs ship with an empty body; that is accepted practice here. For anything non-trivial, follow the structure used in PR #84 ([Add table comments to SCHEMA_DATA.Models](https://github.com/koedame/rails-mermaid_erd/pull/84)):
  ```markdown
  ### Motivation / Background
  <why this change is needed — link Rails docs / issues if relevant>

  ### Detail
  <what changed and any design notes a reviewer needs>
  ```
  For UI-affecting changes, attach a screenshot or short clip (PR #95 is an example).
- **One PR ≈ one concern.** Multi-step refactors like #136 list the bullets in the body but stay scoped to a single theme.

### Natural language
All public-facing development artifacts are written in **English**:
- Pull Request titles and descriptions
- Issue titles and descriptions
- Commit messages
- Code comments, identifier names, and documentation under `/docs`

`README.md` (English) is the canonical README; each UI locale has a translation at `README.<locale>.md` (e.g. `README.ja.md`, `README.zh-CN.md`). Update the English README in the same PR as a user-facing change and keep the translations and the language-switcher list in sync where you can; the English version is authoritative if they diverge. UI strings in `lib/templates/index.html.erb` live in the `window.i18n` block and must be kept in sync across every locale listed in `window.locales`.

## CI/CD
Four GitHub Actions workflows check the repository:

| Workflow                                    | Triggers                                              | What it runs                                                                                              |
| ------------------------------------------- | ----------------------------------------------------- | --------------------------------------------------------------------------------------------------------- |
| `.github/workflows/run-test.yml`            | push / PR to `main` or `develop`                      | `bundle exec rspec` against the dummy app on PostgreSQL 14, across a Ruby × Rails matrix (see Appraisals), and the README's Installation steps on a new Rails app (`script/check-readme-install.sh`) |
| `.github/workflows/coding-style-check.yml`  | push / PR to `main` or `develop`                      | `bundle exec standardrb` (StandardRb) on Ruby 3.4                                                         |
| `.github/workflows/codeql-analysis.yml`     | push / PR to `develop`, plus a weekly cron            | CodeQL Ruby analysis                                                                                      |
| `.github/workflows/audit.yml`               | push to `main` or `develop`, PR that changes a lock file or a vendored bundle, plus a weekly cron | `bundler-audit`, and `npm audit` of the Tailwind build tool and of the vendored JS bundles |

CI uses `ruby/setup-ruby` and a `services.postgres` container directly — no `compose.ci.yml`. Dependabot watches three ecosystems — Docker, Bundler, and GitHub Actions (see `.github/dependabot.yml`). Minor and patch gem updates arrive together as one weekly PR on a `dependabot/bundler/bundler-minor-patch-<hash>` branch (titled "Bump the bundler-minor-patch group with N updates", or "Bump <gem> from X to Y in the bundler-minor-patch group" when only one gem changed), so `Gemfile.lock` is updated and tested once instead of conflicting across many PRs. Major gem updates and security updates still open one PR per gem. Dependabot PRs are merged once CI is green.

If one gem in the group PR breaks CI, comment `@dependabot ignore <gem> minor version` (or `patch version`, or just `@dependabot ignore <gem>`) on it. Dependabot closes the PR and leaves that gem out of later group PRs; `@dependabot unignore <gem>` brings it back.

### Matrix testing with Appraisal
The supported Ruby × Rails matrix is declared in `Appraisals` at the repo root. Each appraisal produces a separate `gemfiles/*.gemfile` (committed). The per-Rails `*.gemfile.lock` files are **gitignored** (a single lockfile cannot satisfy every Ruby in a row's range, so CI resolves them fresh on each job). CI iterates all combinations declared in `.github/workflows/run-test.yml`.

Local commands inside the dev container:

```bash
# Regenerate gemfiles/*.gemfile after editing Appraisals
docker compose exec devcontainer bundle exec appraisal install

# Run rspec against one appraisal (Rails 7.2 example; install its gems first)
docker compose exec -e BUNDLE_GEMFILE=/workspace/gemfiles/rails_7_2.gemfile devcontainer bundle install
docker compose exec -e BUNDLE_GEMFILE=/workspace/gemfiles/rails_7_2.gemfile devcontainer bundle exec rspec
```

The dev container is pinned to a single Ruby version, so only appraisals compatible with that Ruby can be exercised locally; the rest are validated in CI. When adding or removing an appraisal, also update the `matrix.include:` list in `.github/workflows/run-test.yml`.

## Development Best Practices
1. Add or extend tests in `spec/` before changing `Builder` behavior. The dummy app's models (`spec/dummy/app/models/*.rb`) are the contract — extend them to cover new association cases.
2. Run `bundle exec standardrb` (or `--fix`) before pushing; CI fails on style violations.
3. Update documentation in the same PR as the code change, including the README translations (`README.<locale>.md`) when relevant; English (`README.md`) is canonical.
4. Keep PRs focused on a single concern; split unrelated refactors into separate branches.
5. Write all development communication in English (see [Natural language](#natural-language)).

## Troubleshooting

### Common Issues

1. Container fails to start or stops immediately
```bash
# Check the container logs
docker compose logs devcontainer
docker compose logs db
```

2. Database connection issues
```bash
# Verify the database is running
docker compose ps

# Reset the database
docker compose exec -w /workspace/spec/dummy devcontainer bundle exec rails db:reset RAILS_ENV=test
```

3. Bundle install fails
```bash
# Remove the bundle volume and try again
docker compose down -v
docker compose up -d
docker compose exec devcontainer bundle install
```

### Full Environment Reset
If you encounter persistent issues, you can completely reset the development environment:

```bash
# Remove all containers and volumes
docker compose down -v

# Rebuild from scratch
docker compose up -d --build

# Reinstall dependencies
docker compose exec devcontainer bundle install

# Reset test database
docker compose exec -w /workspace/spec/dummy devcontainer bundle exec rails db:reset RAILS_ENV=test
```

## Contact
For issues or questions, please create a GitHub Issue.
