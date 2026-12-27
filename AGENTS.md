# AGENTS.md

## Purpose

This repository is a dedicated Homebrew tap for `MyOSS` command-line tools.

Keep work in this repository focused on Homebrew packaging, formula maintenance, release updates, and tap automation.

Do not use this repository for implementing application features from upstream projects such as `cli-bot` itself.

## Current Scope

Current formulae:

- `Formula/cli-bot.rb`
- `Formula/gmail-tool.rb`
- `Formula/joedocs.rb`
- `Formula/passalong.rb`

Intended future install patterns:

- `brew install joelee/oss/cli-bot`
- `brew install joelee/oss/joedocs`
- `brew install joelee/oss/passalong`
- `brew install joelee/oss/camwatch`

The repository name is intended to map to the GitHub repository `joelee/homebrew-oss`.

## Current State

- The tap has been scaffolded locally.
- A `cli-bot` formula exists and installs from the published crates.io package.
- The formula currently targets `cli-bot` version `0.1.1`.
- The formula checksum currently matches the crates.io release metadata.
- A GitHub Actions workflow for Linux and macOS exists at `.github/workflows/test-formula.yml`.
- The workflow runs `brew install`, `brew test`, and `brew audit` for each formula a change touches.

## Important Constraints

- This repository should stay packaging-focused.
- Upstream application changes belong in the upstream repositories, not here.
- Formula tests should avoid requiring live network access or a running Ollama instance.
- Prefer small, direct formula updates over broad tap refactors.
- Keep install instructions and caveats aligned with upstream defaults, especially the default Ollama model.

## Formula Notes

`Formula/cli-bot.rb` currently:

- installs from `https://static.crates.io/crates/cli-bot/cli-bot-0.1.1.crate`
- uses the checksum of the published crates.io artifact, not the local `target/package` archive
- builds with `cargo install`
- depends on `rust` at build time
- includes `caveats` about Ollama and the default `lfm2:latest` model

`Formula/joedocs.rb`:

- installs from `https://static.crates.io/crates/joedocs/joedocs-<version>.crate`, starting at 0.1.0
- uses the checksum of the published crates.io artifact
- builds with `cargo install`, depending on `rust` at build time (the crate needs Rust 1.99 or later)
- needs `git` at run time and uses the system one, so it declares no `git` dependency
- has a `service` block, so `brew services start joedocs` runs `joedocs serve` at login, logging to `var/log/joedocs.log`
- includes `caveats` pointing to `storage.home` in `~/.config/joedocs/config.toml`, `joedocs init`, `project add`, `key create`, and `brew services`
- its test creates a store, a project and a key in the test folder through `JOEDOCS__STORAGE__*` overrides, runs `joedocs check`, and checks `GET /health` of `joedocs serve` on a free local port, so it needs no network
- is bumped by the Bump Formula workflow, which sets `url` and `sha256` from crates.io

`Formula/passalong.rb`:

- installs from `https://static.crates.io/crates/passalong/passalong-<version>.crate`, starting at 0.1.5
- uses the checksum of the published crates.io artifact
- builds with `cargo install`, depending on `rust` at build time (the crate needs Rust 1.98 or later)
- includes `caveats` pointing to `passalong init`, `passalong check`, and `passalong service-install`
- its test stores and prints text through a local store in the test folder, so it needs no SSH server or network
- is bumped by the Bump Formula workflow, which sets `url` and `sha256` from crates.io; `scripts/update-homebrew-formula.sh vX.Y.Z [TAP_DIR]` in the upstream repository does the same by hand

## Release Update Flow

Formula bumps are automated; `docs-release.md` has the details and the
one-time setup.

- `.github/workflows/bump-formula.yml` runs on a `formula-release`
  `repository_dispatch` from an upstream release workflow (payload
  `{"formula": ..., "version": ...}`), daily on a schedule, and by hand. It
  runs `scripts/bump-formula.sh`, opens a `bump/<formula>-<version>` pull
  request titled `<formula> <version>`, and turns on auto-merge.
- It authenticates as a GitHub App (`TAP_BOT_CLIENT_ID` variable,
  `TAP_BOT_PRIVATE_KEY` secret), because pull requests opened with the
  default `GITHUB_TOKEN` do not start the Test Formula workflow.
- `test-formula.yml` builds, tests and audits only the formulae whose
  `Formula/<name>.rb` a pull request or push changes. A change to the
  workflow or its scripts, the weekly schedule and a manual run test every
  formula; a change that touches no formula tests none.
- It runs `scripts/test-formula.sh` on `ubuntu-24.04` and `macos-latest`.
  Linux must pass, so every formula must build and pass its test on Linux
  too. macOS may go without a runner (GitHub often has none free), with a
  warning; a macOS test that ran and failed fails the check.
  `scripts/runner-gate.sh` tells the two apart. It is a copy from
  `joelee/joedocs-mcp`, where its tests are: change it there first.
- Never add a self-hosted runner: the repository is public.
- The branch ruleset requires the `All formulae pass` check from
  `test-formula.yml`, so a bump merges only when the formula it changes
  builds, tests and audits as above. The check also passes when no formula was chosen.
- `scripts/bump-formula.sh FORMULA [VERSION]` sets `url` and `sha256` from
  crates.io for `cli-bot`, `joedocs` and `passalong`. For `gmail-tool` it
  runs `scripts/update-homebrew-formula.sh` from gmail-tool's default branch
  with `uv.lock` from the release tag, which regenerates the whole formula.
- When adding a formula, add it to the case statement in
  `scripts/bump-formula.sh` and the choices and list in `bump-formula.yml`.
  `test-formula.yml` finds formulae in `Formula/` by itself.

To bump by hand, run `scripts/bump-formula.sh <formula> [X.Y.Z]`, validate as
below, then commit and push.

## Known Gaps

- The tap has been prepared locally but may not yet be pushed to GitHub.
- Homebrew validation was not run locally in the original scaffolding session because that environment was Linux, not macOS.
- Additional formulae such as `camwatch` have not yet been added.

## Suggested Next Steps

1. Push this repository to `https://github.com/joelee/homebrew-oss`
2. Let the GitHub Actions workflow validate the tap
3. Test `brew install joelee/oss/cli-bot` on a real macOS machine
4. Add more formulae under `Formula/` as needed
5. Build bottles so users do not compile from source

## Verification

Useful commands for a Homebrew-focused session on macOS or Linux. Homebrew refuses
formulae from untrusted taps. Run `brew trust joelee/oss` after tapping a
local folder, as the workflow does: it then records the folder, while run
before tapping it records the GitHub name, which a local tap never matches.
Do not set the deprecated `HOMEBREW_NO_REQUIRE_TAP_TRUST`.

```bash
brew tap joelee/oss /path/to/homebrew-oss
brew trust joelee/oss
scripts/test-formula.sh cli-bot   # install from source, test, audit
```

`scripts/test-formula.sh` works with the Bash 3.2 that macOS has: keep it so.
