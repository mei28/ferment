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

### Fixed
- `ferment st` works again on mutagen 0.18. The old template referenced
  `.Alpha.URL` / `.AlphaState.Problems`, which that release's API model
  doesn't have, so every `st` silently fell back to mutagen's raw output.
  The template now reads the endpoint's protocol/user/host/path fields and
  ferment reassembles the display URL itself.
- `st` columns line up. Widths are applied inside the color escapes now;
  `printf %b` never padded, so STATUS / CFL / PRB drifted with content.
- `st` (and `watch`, `why`, `pick`) showed **all** sync sessions on the
  daemon, not just the current project's — confusing when several projects
  used ferment at once. Status and detail views are now scoped to the
  current directory's project, consistent with `up` / `down`, and warn+exit
  when run outside a project directory. ([#3](https://github.com/mei28/ferment/issues/3))

### Added
- `ferment prune` (alias `gc`) — terminate sessions whose local endpoint
  directory is gone, typically a git worktree removed without `ferment down`
  first. Once the worktree is gone, so is the project file needed to
  terminate its sessions. `-n` / `--dry-run` lists without terminating,
  `-y` / `--yes` skips the confirmation prompt. Only endpoints that are
  provably local and provably missing are touched.
- `ferment up` in a linked git worktree derives a worktree-specific project
  file from the main worktree's `mutagen.yml`: session names and beta URLs
  gain a `-<branch>` suffix, so each worktree syncs to its own remote
  directory instead of colliding with the main one. `alpha` and the base
  file are left untouched. A project file you wrote yourself in the worktree
  is used as-is. See SPEC §5.1.
- `uninstall.sh` — counterpart to `install.sh`. Scans well-known prefixes
  (`FERMENT_PREFIX`, `~/.local/bin`, `~/bin`, `/usr/local/bin`, and
  `command -v ferment`), removes the binary and the completions
  `install.sh` placed, and points Homebrew / nix users at their native
  uninstall commands. Prompts for confirmation; `FERMENT_FORCE=1` skips.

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
