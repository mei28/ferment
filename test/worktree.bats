#!/usr/bin/env bats
#
# Covers per-worktree project file derivation: running `up` inside a linked
# git worktree syncs *that* worktree to its own remote directory instead of
# fighting the main worktree over one session name.

load helpers/common

setup() {
  ferment_setup
  MAIN="${WORKDIR}/repo"
  WT="${WORKDIR}/wt-x"
  mkdir -p "$MAIN"
  git -C "$MAIN" init -q .
  git -C "$MAIN" -c user.email=t@example.com -c user.name=t \
      commit -q --allow-empty -m init
  git -C "$MAIN" worktree add -q -b feat/x "$WT" >/dev/null 2>&1

  cat > "${MAIN}/mutagen.yml" <<'EOF'
sync:
  defaults:
    mode: two-way-resolved
  proj-code:
    alpha: "."
    beta: "dev@host:/srv/proj"
  proj-assets:
    alpha: "./assets"
    beta: "dev@host:/srv/proj/assets"
EOF
}
teardown() { ferment_teardown; }

@test "up in a linked worktree derives a project file from the main worktree" {
  cd "$WT"
  run_ferment up
  [ "$status" -eq 0 ]
  [ -f "${WT}/mutagen.yml" ]
  grep -q "proj-code-feat-x:"   "${WT}/mutagen.yml"
  grep -q "proj-assets-feat-x:" "${WT}/mutagen.yml"
}

@test "derived beta paths get the worktree suffix, alpha is untouched" {
  cd "$WT"
  run_ferment up
  [ "$status" -eq 0 ]
  grep -q 'beta: "dev@host:/srv/proj-feat-x"'        "${WT}/mutagen.yml"
  grep -q 'beta: "dev@host:/srv/proj/assets-feat-x"' "${WT}/mutagen.yml"
  grep -q 'alpha: "\."'                              "${WT}/mutagen.yml"
  grep -q 'alpha: "\./assets"'                       "${WT}/mutagen.yml"
}

@test "derived file carries a marker and keeps the base file untouched" {
  cd "$WT"
  run_ferment up
  [ "$status" -eq 0 ]
  grep -q "ferment:worktree feat-x" "${WT}/mutagen.yml"
  grep -q "proj-code:"              "${MAIN}/mutagen.yml"
  ! grep -q "feat-x"                "${MAIN}/mutagen.yml"
}

@test "a derived file is regenerated so base edits propagate" {
  cd "$WT"
  run_ferment up
  [ "$status" -eq 0 ]
  # Base gains a session; the worktree must pick it up on the next up.
  printf '  proj-docs:\n    alpha: "./docs"\n    beta: "dev@host:/srv/docs"\n' \
    >> "${MAIN}/mutagen.yml"
  run_ferment up
  [ "$status" -eq 0 ]
  grep -q "proj-docs-feat-x:" "${WT}/mutagen.yml"
}

@test "an inherited copy of the base file is replaced by the derived one" {
  cp "${MAIN}/mutagen.yml" "${WT}/mutagen.yml"
  cd "$WT"
  run_ferment up
  [ "$status" -eq 0 ]
  [[ "$output" == *"overwriting"* ]]
  grep -q "proj-code-feat-x:" "${WT}/mutagen.yml"
}

@test "a hand-written worktree project file is left alone" {
  cat > "${WT}/mutagen.yml" <<'EOF'
sync:
  my-own-session:
    alpha: "."
    beta: "dev@host:/srv/mine"
EOF
  cd "$WT"
  run_ferment up
  [ "$status" -eq 0 ]
  grep -q "my-own-session:" "${WT}/mutagen.yml"
  ! grep -q "feat-x" "${WT}/mutagen.yml"
}

@test "the main worktree is never derived" {
  cd "$MAIN"
  run_ferment up
  [ "$status" -eq 0 ]
  grep -q "proj-code:" "${MAIN}/mutagen.yml"
  ! grep -q "ferment:worktree" "${MAIN}/mutagen.yml"
}

@test "up in a worktree fails when the main worktree has no project file" {
  rm "${MAIN}/mutagen.yml"
  cd "$WT"
  run_ferment up
  [ "$status" -ne 0 ]
  [[ "$output" == *"no project file"* ]]
}

@test "a detached worktree falls back to its directory name for the slug" {
  git -C "$WT" checkout -q --detach
  cd "$WT"
  run_ferment up
  [ "$status" -eq 0 ]
  grep -q "proj-code-wt-x:" "${WT}/mutagen.yml"
}
