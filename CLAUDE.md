# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

A Ruby gem that adds a `mermaid_erd` Rake task to a host Rails app. The task introspects the app's ActiveRecord models and emits a single self-contained HTML file at `<app_root>/mermaid_erd/index.html` containing a Vue 3 + Mermaid.js editor (Tailwind + i18n, all inlined — no build step). The generated file is meant to be opened directly in a browser or hosted statically.

## Commands

All commands run inside the dev container (`docker compose exec devcontainer ...`) unless noted. The dummy app and CI both run on PostgreSQL 14 (`pg` is the only DB driver wired into the dev container), so the test DB must be Postgres.

```bash
# First-time setup (after `docker compose up -d`):
docker compose exec devcontainer bundle install
docker compose exec -w /workspace/spec/dummy devcontainer bundle exec rails db:setup RAILS_ENV=test

# Run the full RSpec suite (coverage via SimpleCov drops in /coverage):
docker compose exec devcontainer bundle exec rspec

# Run a single spec file or example:
docker compose exec devcontainer bundle exec rspec spec/rails-mermaid_erd/builder/model_data_spec.rb
docker compose exec devcontainer bundle exec rspec spec/rails-mermaid_erd/builder/model_data_spec.rb:6

# Lint (StandardRb — enforced in CI):
docker compose exec devcontainer bundle exec standardrb
docker compose exec devcontainer bundle exec standardrb --fix

# Exercise the generator end-to-end against the dummy app — writes spec/dummy/mermaid_erd/index.html:
docker compose exec -w /workspace/spec/dummy devcontainer bundle exec rails mermaid_erd RAILS_ENV=test

# Run rspec against one row of the matrix (Rails 7.2 example; install its gems first):
docker compose exec -e BUNDLE_GEMFILE=/workspace/gemfiles/rails_7_2.gemfile devcontainer bundle install
docker compose exec -e BUNDLE_GEMFILE=/workspace/gemfiles/rails_7_2.gemfile devcontainer bundle exec rspec

# Regenerate gemfiles/*.gemfile after editing Appraisals at the repo root:
docker compose exec devcontainer bundle exec appraisal install
```

CI runs natively on GitHub Actions via `ruby/setup-ruby` + `services.postgres` (no `compose.ci.yml` — that file is gone). `compose.yml`/`Dockerfile` are local-dev only and pinned to a single Ruby; the dev container can only exercise matrix rows whose Rails supports that Ruby. The full Ruby × Rails matrix lives in `Appraisals` (repo root) and `.github/workflows/run-test.yml` — keep both in sync. The `gemfiles/*.gemfile` files are committed; their lockfiles are gitignored and resolved fresh per Ruby in CI. Regenerate the gemfiles with `bundle exec appraisal install` after editing `Appraisals`.

## Architecture

- **`lib/tasks/mermaid_erd.rake`** — the `mermaid_erd` Rake task (and `mermaid_erd:print`), loaded by `lib/rails-mermaid_erd/railtie.rb`. It calls `Builder.model_data`, then evaluates `lib/templates/index.html.erb` with `version`, `app_name`, `logo`, `result` (the schema dump), and `viewer_defaults` in scope, and writes the rendered HTML to the path from `Configuration#result_path`. ERB binding is the entire integration contract between Ruby and the front-end.

- **`lib/rails-mermaid_erd/builder.rb`** — the only nontrivial Ruby. Calls `Rails.application.eager_load!`, walks `ActiveRecord::Base.descendants`, and emits `{Models: [...], Relations: [...]}`. Three things to know before touching it:
  1. **One relation line per stored link, not per model pair.** Every association is filed under the link it describes (`link_key`): a foreign key column (`belongs_to` on the model holding it, `has_many`/`has_one` on the model it references), a join table (both sides of HABTM), or — for `through:` associations, which store nothing of their own — the pair of models. Only after every model is read does `relation_for` turn each group into one line, so glyphs and grouping never depend on which model sorts first. A foreign key line always puts the referenced model on the left: `||` or `|o` (if any `belongs_to` on that column is optional), then `o{`, or `o|` when only `has_one` points back. Two associations on different columns between the same models are deliberately two lines. Resolve a new association kind through `link_key` rather than searching `Relations` for a line to append to.
  2. **Model name resolution** goes through `get_reflection_model_name`, which asks Rails for the target class first, and when there is none honors `class_name:`, then `through:` + `source_type:` (polymorphic source) or the source association's own target, else falls back to `reflection.class_name`. An association that yields no name either way is left undrawn. The dummy app deliberately exercises all three (`Author` is `users`, `comment_posts` is `has_many :through`, `images` uses `class_name: "UserImage"`).
  3. **Single table inheritance is drawn per table.** A subclass sharing its base class's table (`Complaint < Comment`) is not an entity of its own: its associations are walked with the base class's (`hierarchy_reflections`; inherited and sibling declarations of the same link fold into one line, labelled once per name, while the same name on another column stays its own line), and any association targeting a subclass is resolved to the base class name. Resolve new target names through the same `sti_base_names` map, or the diagram gets orphan subclass nodes.

  4. **A column is a key when the database or an association says so.** Primary keys come from `primary_key` (an array on Rails 7.1+ for a composite key, so every column of it is `PK`). A column is `FK` if a foreign key constraint covers it, or if a `belongs_to` names it (polymorphic included, its `*_type` column is not a key), or if a `has_many` / `has_one` on another model names it on this table. Many applications add no constraints, so the constraint alone leaves them with no `FK` columns and Keys Only shows just `id`. A `belongs_to` marks its own column even when its target is in `ignore_tables`.

  HABTM join tables emitted by Rails with `HABTM_` in the name and tables that don't exist yet are skipped — don't add filtering elsewhere.

- **`lib/rails-mermaid_erd/configuration.rb`** — reads `config/mermaid_erd.yml` from the host app via `Rails.root`. Keys: `result_path` (defaults to `mermaid_erd/index.html`), `ignore_tables`, and `viewer_defaults` (`models` and `columns`, the view the viewer opens on and returns to on Reset). Keep new keys backwards-compatible (the merge happens on top of a hardcoded default hash), and validate values eagerly with an `ArgumentError` that names the key.

- **`lib/templates/index.html.erb`** — Vue 3, Mermaid.js, and Tailwind, all in one file. The two JS bundles and the Tailwind stylesheet (`tailwind.css`, built with the Tailwind CLI from `script/tailwind/` and checked in) are vendored under `lib/templates/vendor/` and inlined at render time (see `RailsMermaidErd.read_gem_asset` in `lib/rails-mermaid_erd.rb`) so the generated HTML has no CDN dependency at runtime — see `lib/templates/vendor/README.md` for the refresh procedure, `CHECKSUMS.txt`, and `LICENSES.md`. **Rebuild `tailwind.css` whenever you add or change a Tailwind class in the template** (the browser no longer compiles classes at runtime). **Regenerate `lib/templates/vendor/LICENSES.md` (`node script/licenses/generate.mjs`) whenever a vendored file or the inline Heroicons change**: the gem and every generated HTML carry its text, and a spec fails if its checksums drift from `CHECKSUMS.txt`. Never reintroduce the Tailwind Play CDN script: it has no licence that allows redistributing it. Schema is injected via `window.SCHEMA_DATA = <%= result.to_json %>`, and the configured starting view via `window.VIEWER_DEFAULTS` (a saved state in the hash wins over it; `reset` and a hash that leaves a field out fall back to it). UI state (selected models, toggles) is serialized to the URL hash as base64 JSON, so links are shareable. Any new field you add in `Builder` is visible here automatically via that JSON dump — coordinate naming. i18n strings live in the `window.i18n` block; every locale in `window.locales` must be kept in sync. Mermaid 10+ made `mermaid.render` asynchronous, so `reRender` must stay `async`/`await`; the call sites are fire-and-forget on purpose.

## Test strategy

`spec/dummy` is a real (minimal) Rails app whose models intentionally cover every association edge case the builder handles — read `spec/dummy/app/models/*.rb` and `spec/dummy/db/schema.rb` as the spec of the spec. When changing `Builder`, the right move is usually to add a model/association to the dummy app and extend `spec/rails-mermaid_erd/builder/model_data_spec.rb` rather than mocking; the expected arrays in that file are exhaustive `match_array` assertions, so additions there are deliberate.

Most front-end behaviour in `lib/templates/index.html.erb` is pinned at the source level in `spec/rails-mermaid_erd/rake_task_spec.rb`. Layout is the exception: class names say nothing about whether the page fits the window, so `spec/rails-mermaid_erd/viewer_layout_spec.rb` renders the viewer in headless Chrome (via Ferrum) and asserts on measured sizes. Extend that file when changing how the page is laid out. The README promises the viewer makes no network requests, so `spec/rails-mermaid_erd/viewer_network_spec.rb` opens it in headless Chrome, draws a diagram, copies the Mermaid code, saves the SVG and PNG, and fails on any request that is not `file:` or `data:`; the CDN-hostname check in `rake_task_spec.rb` cannot see requests made by the bundled scripts. `spec/rails-mermaid_erd/large_schema_spec.rb` generates a 300+ model app (`spec/support/large_schema.rb`, not shipped in the gem), runs the rake task on it, compares the output with the plan, and draws every model; `viewer_export_spec.rb` checks the SVG and PNG downloads.

## Contribution conventions

Detailed in `docs/DEVELOPMENT.md` ("Contributing" section). Highlights to apply without re-reading:

- **Language**: every PR title, PR body, issue, commit message, code comment, and `/docs` file is written in **English**. `README.md` (English) is the canonical README; each UI locale has a translation at `README.<locale>.md` (e.g. `README.ja.md`, `README.zh-CN.md`). Update the English README in the same PR as a user-facing change and keep the translations and the language-switcher list in sync as far as you can — the English version is authoritative if they drift. UI strings in `lib/templates/index.html.erb` have one entry per locale in the `window.i18n` block (mirroring `window.locales`); keep every locale in sync.
- **Branches**: `feature/<kebab-case>` for work, `release/vX.Y.Z` for releases. Target `develop` for everything except the release `→ main` PR.
- **Commit messages**: English, imperative mood, single subject line. **No Conventional Commits prefixes** (`feat:`/`fix:` are not used here). Examples from history: `Add zoom and drag mouse controls`, `Fix a typo`, `Avoid unnecessary loading on Rails boot`. Version-bump commits use the bare subject `vX.Y.Z`, hand-written after `bundle exec bump <level> --no-commit` (see `RELEASE.md`) so the bump can be grouped with the regenerated `docs/example.html`.
- **PR titles**: same imperative-English style as commits. Release PRs use the fixed title `Release/vX.Y.Z`.
- **PR bodies**: empty bodies are acceptable for small PRs (the merged history confirms this). For non-trivial changes, use the `### Motivation / Background` + `### Detail` structure modeled by [PR #84](https://github.com/koedame/rails-mermaid_erd/pull/84). Attach screenshots for UI changes.

## Release flow

Full procedure in `RELEASE.md`. Two-PR GitFlow pattern: from a single `release/vX.Y.Z` branch, open one PR into `develop` and another into `main` with the title `Release/vX.Y.Z` (empty body OK) — both must merge so the bump lands on both lines. `develop` is the default integration branch; `main` only moves on release. After merging, `rake build` and `rake release` run on the host (not the container) to push to RubyGems. SemVer applies: patch for bug fixes / dependency bumps, minor for backwards-compatible features, major for breaking changes.
