# ferment

> A thin Mutagen wrapper that ferments your file changes.

[日本語版 README はこちら](README.ja.md)

[Mutagen](https://mutagen.io) is powerful, but the day-to-day commands
(`mutagen sync ...`, `mutagen project ...`) are long, and the raw status
output is hard to scan. `ferment` wraps that with three things:

1. **Project-file first.** Builds on top of `mutagen project` so each
   project's sync setup lives in a `mutagen.yml`.
   Switching projects becomes `cd && ferment up`.
2. **Short subcommands.** `ferment up` / `down` / `st` / `flush` instead
   of the long mutagen incantations.
3. **A readable, colored one-line status.** Connection state, sync state,
   conflicts and problems per session, with `ferment watch` for live updates.

## Why the name?

mutagen = "an agent that causes mutation". ferment = "an agent that causes
(slow, biological) change". A wrapper that quietly ferments your file
changes into propagation across hosts.

## Install

Three channels, in order of priority.

### curl (fastest, zero dependencies beyond curl)

```sh
curl -fsSL https://raw.githubusercontent.com/mei28/ferment/main/install.sh | sh
```

Installs to `~/.local/bin/ferment` by default. Override with
`FERMENT_PREFIX=/usr/local/bin`, or pin a version with `FERMENT_REF=v0.1.0`.

To remove it again:

```sh
curl -fsSL https://raw.githubusercontent.com/mei28/ferment/main/uninstall.sh | sh
```

The uninstaller asks for confirmation (set `FERMENT_FORCE=1` to skip),
removes the binary plus the completions it installed, and points
Homebrew / nix users at `brew uninstall` / `nix profile remove`.

### nix

```sh
nix profile install github:mei28/ferment

# In a flake:
# inputs.ferment.url = "github:mei28/ferment";
# home.packages = [ inputs.ferment.packages.${system}.default ];
```

### Homebrew

The formula lives in this repository (single-repo layout). On first install,
tap with an explicit URL once, then install normally:

```sh
brew tap mei28/ferment https://github.com/mei28/ferment.git
brew install ferment
```

After that, `brew update && brew upgrade` keeps it fresh.

**Dependency:** [mutagen](https://mutagen.io) ≥ 0.18. `ferment st` and
`ferment prune` read `mutagen sync list --template` against the 0.18 API
model; on older daemons the template is rejected and `st` falls back to
mutagen's raw output (`prune` fails with a clear message).

## 30-second tour

```sh
cd ~/projects/myproj
ferment init             # generate ./mutagen.yml
ferment edit             # edit alpha/beta for your environment
ferment up               # start all syncs declared in the project file
ferment st               # one-line color summary
ferment watch            # live status, refreshes every 2 seconds (Ctrl-C to exit)
ferment flush            # force-flush this project's sessions now
ferment down             # stop everything
```

## Reading `ferment st`

```
NAME                    A   B   STATUS                CFL  PRB  ALPHA <-> BETA
myproj-code             ✓   ✓   Watching              0    0    /home/u/myproj <-> dev@host:/srv/myproj
myproj-assets           ✓   ✗   Disconnected          0    1    /home/u/myproj/assets <-> dev@host:/srv/myproj/assets
```

- **A / B**: connection state of alpha / beta (✓ connected, ✗ disconnected)
- **STATUS**: green = idle/watching, yellow = transferring, red = paused/halted/disconnected
- **CFL**: number of conflicts
- **PRB**: alpha + beta problem count
- **trailing columns**: alpha URL `<->` beta URL — at a glance, what is syncing where

`st` (and `watch`, `why`, `pick`, and the no-argument `flush` / `pause` /
`resume` / `reset`) are scoped to the current directory's project — they show
and act on that project's sessions only, not every session on the daemon.
Run them from a project directory; outside one, they warn and exit. Pass an
explicit session name to `flush` / `pause` / `resume` / `reset` / `why` to
act on that session regardless of the current project.

## Subcommand reference

| Command | What it does |
|---|---|
| `ferment init [name]` | generate a `mutagen.yml` template |
| `ferment up` / `start` | `mutagen project start` |
| `ferment down` / `stop` | `mutagen project terminate` |
| `ferment reload` | `down` then `up` |
| `ferment st` / `status` / `ls` | colored one-line summary |
| `ferment watch` | re-render `st` every 2 seconds |
| `ferment mon` | raw `mutagen sync monitor` stream |
| `ferment why [session]` | per-session detail (`mutagen sync list --long`) |
| `ferment flush [session]` | flush (defaults to this project's sessions) |
| `ferment pause` / `resume` / `reset` | same shape as `flush` |
| `ferment prune [-n\|-y]` | terminate sessions whose local directory is gone |
| `ferment pick` | fzf-pick a session name and print it to stdout |
| `ferment edit` | open project file in `$EDITOR` |
| `ferment path` | print absolute path of the project file |
| `ferment daemon` | `mutagen daemon status` |
| `ferment completion <shell>` | print a `bash` / `zsh` / `fish` completion script |

### Global flags

- `-v`, `--verbose` — echo each underlying `mutagen` invocation before
  running it. Useful when you want to see exactly what ferment is
  delegating to. Works in any position:

  ```sh
  ferment -v flush
  ferment flush --verbose
  ```

  Sample output:

  ```
  $ mutagen sync flush --label-selector io.mutagen.project=proj_abc123…
  ✓ flush this project's sessions
  ```

## Git worktrees

Running `ferment up` inside a linked worktree would otherwise fight the main
worktree: same session names, same beta path. Instead ferment derives a
worktree-specific project file from the main worktree's `mutagen.yml` and
writes it into the worktree, suffixing every session name and every beta URL
with the branch name (`/` folded to `-`):

```
main worktree   proj-code         .  <->  dev@host:/srv/proj
worktree feat/a proj-code-feat-a  .  <->  dev@host:/srv/proj-feat-a
```

So a worktree syncs to its own remote directory, and only the worktrees you
actually run `up` in are synced at all. `alpha` is left as written — the
derived file lives at the worktree root, so `.` still means this worktree.
The base `mutagen.yml` is never modified.

The derived file is regenerated on every `up`, so edits to the base file
propagate. A worktree project file you wrote yourself (one that isn't a copy
of the base and carries no `# ferment:worktree` marker) is left alone. If you
track `mutagen.yml` in git, add it to `.gitignore` or expect the worktree to
show up dirty.

When a worktree is deleted without `ferment down`, its sessions survive with
nothing on the local side — and the project file needed to terminate them is
gone with the directory. `ferment prune` finds and terminates exactly those:

```sh
ferment prune -n     # list them, terminate nothing
ferment prune        # list, then ask before terminating
ferment prune -y     # no prompt (for scripts and worktree-removal hooks)
```

Only endpoints that are provably local and provably missing count as
orphaned. A remote endpoint can be unreachable for a hundred boring reasons,
so those are never touched.

Unlike the other commands, `prune` is not scoped to the current project: what
it looks for are sessions whose directory — and whose project file with it —
is gone, so there is nothing left to identify a project by.

Mutagen creates the remote directory for a new worktree if its parent
exists; if the parent doesn't, create it once over ssh.

## Shell completions

`ferment` ships completions for bash, zsh, and fish. The installer drops
them into the usual locations automatically, but you can (re)install or
update them any time:

```sh
# bash
ferment completion bash > ~/.local/share/bash-completion/completions/ferment

# zsh — write into a directory on $fpath, then re-run compinit
ferment completion zsh > "${fpath[1]}/_ferment"

# fish
ferment completion fish > ~/.config/fish/completions/ferment.fish
```

The completion suggests subcommands, the `-v` / `--help` / `--version`
flags, the `bash` / `zsh` / `fish` arguments to `ferment completion`,
and live session names for `flush` / `pause` / `resume` / `reset` /
`mon` / `why`.

## direnv integration

Auto-start the project when entering its directory:

```sh
# .envrc
if [ -f mutagen.yml ]; then
  ferment up 2>/dev/null || true
fi
```

After `direnv allow`, `cd`'ing into the project starts it automatically.
**Don't auto-`down`** — it tends to kill long-running syncs you wanted to
keep alive. Stop deliberately with `ferment down`.

## Development

```sh
just                     # list recipes
just lint                # bash -n + shellcheck
just test                # bats integration tests
just smoke               # stub mutagen, run a handful of subcommands
just regen-completions   # regenerate completions/ from the embedded source in bin/ferment
just release-prep        # print the release checklist for the current version
```

The completion scripts under `completions/` are generated artifacts.
Edit the embedded heredocs in `bin/ferment` (`cmd_completion`), then run
`just regen-completions` to refresh the static files.

## License

MIT
