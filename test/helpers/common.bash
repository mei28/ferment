# Shared setup for ferment bats tests.
#
# Each test gets its own temp dir on PATH that contains the stub mutagen,
# and `cd`s into a separate working dir so `ferment init` etc. cannot
# escape the sandbox.

REPO_ROOT="$( cd "$( dirname "${BASH_SOURCE[0]}" )/../.." && pwd )"
FERMENT="${REPO_ROOT}/bin/ferment"
STUB_SRC="${REPO_ROOT}/test/helpers/mutagen-stub"
SSH_STUB_SRC="${REPO_ROOT}/test/helpers/ssh-stub"

ferment_setup() {
  TEST_TMP="$(mktemp -d "${BATS_TMPDIR:-/tmp}/ferment.XXXXXX")"
  STUB_BIN="${TEST_TMP}/bin"
  WORKDIR="${TEST_TMP}/work"
  mkdir -p "$STUB_BIN" "$WORKDIR"

  install -m 0755 "$STUB_SRC"     "$STUB_BIN/mutagen"
  install -m 0755 "$SSH_STUB_SRC" "$STUB_BIN/ssh"

  export STUB_MUTAGEN_LOG="${TEST_TMP}/mutagen.log"
  : > "$STUB_MUTAGEN_LOG"

  PATH="$STUB_BIN:$PATH"
  export PATH
  export NO_COLOR=1   # keep assertions free of ANSI noise

  cd "$WORKDIR" || return 1
}

ferment_teardown() {
  if [ -n "${TEST_TMP:-}" ] && [ -d "$TEST_TMP" ]; then
    rm -rf "$TEST_TMP"
  fi
}

# Convenience: run ferment with the stub PATH already in place.
run_ferment() {
  run "$FERMENT" "$@"
}

# Project identifier that a "started" test project advertises. Mirrors the
# value `mutagen project start` writes to the lock file and stamps onto each
# session as the io.mutagen.project label.
FERMENT_TEST_PROJECT_ID="proj_testidentifier0000000000000"

# Simulate a *started* project in the current work dir: a discoverable
# project file plus the lock file that `mutagen project start` creates (its
# contents are the project identifier used for scoping).
ferment_start_project() {
  : > mutagen.yml
  printf '%s' "$FERMENT_TEST_PROJECT_ID" > mutagen.yml.lock
}
