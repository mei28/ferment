# Changelog

All notable changes to this project will be documented in this file.
Format follows [Keep a Changelog](https://keepachangelog.com/) and
the project tries to follow [SemVer](https://semver.org/).

## [Unreleased]

### Changed
- **BREAKING**: standardize on Mutagen's native project file. `init` now
  generates `mutagen.yml` (was `ferment.yml`), and discovery looks only
  for `mutagen.yml` / `mutagen.yaml`. `ferment.yml` / `ferment.yaml` are
  no longer recognized — rename any existing `ferment.yml` to
  `mutagen.yml`. `up` / `down` now rely on `mutagen project`'s
  auto-discovery and no longer pass `--project-file`.
- **BREAKING**: `flush` / `pause` / `resume` / `reset` with no session
  argument now act on the **current project's** sessions instead of `--all`
  (every session on the daemon). ferment reads the project identifier that
  `mutagen project start` writes to `<project_file>.lock` and selects
  sessions via the `io.mutagen.project` label. Run them from a project
  directory, or pass an explicit session name to target one session
  regardless of project.

### Added
- `uninstall.sh` — counterpart to `install.sh`. Scans well-known prefixes
  (`FERMENT_PREFIX`, `~/.local/bin`, `~/bin`, `/usr/local/bin`, and
  `command -v ferment`), removes the binary and the completions
  `install.sh` placed, and points Homebrew / nix users at their native
  uninstall commands. Prompts for confirmation; `FERMENT_FORCE=1` skips.

### Fixed
- `st` (and `watch`, `why`, `pick`) showed **all** sync sessions on the
  daemon, not just the current project's — confusing when several projects
  used ferment at once. Status and detail views are now scoped to the
  current directory's project, consistent with `up` / `down`, and warn+exit
  when run outside a project directory. ([#3](https://github.com/mei28/ferment/issues/3))

## [0.1.0] - 2026-05-26

Initial release.

### Added
- `ferment` CLI with subcommands: `init`, `up`, `down`, `reload`, `st`,
  `watch`, `mon`, `why`, `flush`, `pause`, `resume`, `reset`, `pick`,
  `edit`, `path`, `daemon`.
- Color-coded one-line status summary (`st`) using `mutagen sync list --template`,
  with a transparent fallback for mutagen < 0.16.
- Live status refresh (`watch`).
- Project file template generator (`init`); accepts both `ferment.yml`
  (preferred) and `mutagen.yml`.
- Shell completions for zsh / bash / fish.
- `install.sh` curl installer, Nix flake (`flake.nix`), and Homebrew
  formula (`Formula/ferment.rb`, single-repo tap layout).
- `justfile` task runner (`lint` / `test` / `smoke` / `release-prep`).
- bats integration suite (`test/*.bats`, 28 cases) covering help/version,
  `init` idempotency, alias dispatch, project-file discovery, and the
  `cmd_st` template fallback path.
- CI lint workflow running `bash -n`, shellcheck, bats, and smoke.

[Unreleased]: https://github.com/mei28/ferment/compare/v0.1.0...HEAD
[0.1.0]: https://github.com/mei28/ferment/releases/tag/v0.1.0
