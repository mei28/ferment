#!/usr/bin/env bats
#
# Covers cmd_prune: detecting sessions whose local endpoint directory is
# gone (typically a removed git worktree) and terminating them.

load helpers/common

setup()    { ferment_setup; }
teardown() { ferment_teardown; }

@test "prune lists sessions whose local endpoint is gone" {
  STUB_MUTAGEN_MODE=orphans run_ferment prune --dry-run
  [ "$status" -eq 0 ]
  [[ "$output" == *"gone-a"* ]]
  [[ "$output" == *"gone-b"* ]]
  [[ "$output" == *"/nonexistent/ferment-test/wt-a"* ]]
}

@test "prune leaves live and remote-only sessions alone" {
  STUB_MUTAGEN_MODE=orphans run_ferment prune --dry-run
  [ "$status" -eq 0 ]
  [[ "$output" != *"live"* ]]
  [[ "$output" != *"remote-only"* ]]
}

@test "prune --dry-run does not terminate anything" {
  STUB_MUTAGEN_MODE=orphans run_ferment prune -n
  [ "$status" -eq 0 ]
  run grep -c "sync terminate" "$STUB_MUTAGEN_LOG"
  [ "$output" -eq 0 ]
}

@test "prune -y terminates exactly the orphaned sessions" {
  STUB_MUTAGEN_MODE=orphans run_ferment prune -y
  [ "$status" -eq 0 ]
  run grep "sync terminate" "$STUB_MUTAGEN_LOG"
  [[ "$output" == *"gone-a"* ]]
  [[ "$output" == *"gone-b"* ]]
  [[ "$output" != *"live"* ]]
  [[ "$output" != *"remote-only"* ]]
}

@test "prune refuses to terminate without a TTY unless -y is given" {
  STUB_MUTAGEN_MODE=orphans run_ferment prune
  [ "$status" -ne 0 ]
  [[ "$output" == *"-y"* ]]
  run grep -c "sync terminate" "$STUB_MUTAGEN_LOG"
  [ "$output" -eq 0 ]
}

@test "prune reports success when nothing is orphaned" {
  STUB_MUTAGEN_MODE=live run_ferment prune
  [ "$status" -eq 0 ]
  [[ "$output" == *"no orphaned sessions"* ]]
}

@test "prune reports success when there are no sessions at all" {
  STUB_MUTAGEN_MODE=empty run_ferment prune
  [ "$status" -eq 0 ]
  [[ "$output" == *"no orphaned sessions"* ]]
}

@test "prune fails loudly when the mutagen template is unsupported" {
  STUB_MUTAGEN_MODE=unsupported run_ferment prune
  [ "$status" -ne 0 ]
  [[ "$output" == *"template"* ]]
}

@test "prune rejects unknown options" {
  run_ferment prune --bogus
  [ "$status" -ne 0 ]
  [[ "$output" == *"--bogus"* ]]
}
