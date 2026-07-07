#!/usr/bin/env bats
#
# Verifies that aliases route to the right `cmd_*` function by inspecting
# the stub mutagen's call log.

load helpers/common

setup()    { ferment_setup; }
teardown() { ferment_teardown; }

last_call() {
  tail -n 1 "$STUB_MUTAGEN_LOG"
}

@test "flush with no args scopes to the current project" {
  ferment_start_project
  run_ferment flush
  [ "$status" -eq 0 ]
  [[ "$(last_call)" == "sync flush --label-selector io.mutagen.project=${FERMENT_TEST_PROJECT_ID}" ]]
}

@test "flush <session> passes session through" {
  run_ferment flush my-session
  [ "$status" -eq 0 ]
  [[ "$(last_call)" == "sync flush my-session" ]]
}

@test "flush with no args warns and exits when there is no project file" {
  run_ferment flush
  [ "$status" -ne 0 ]
  [[ "$output" == *"no project file"* ]]
}

@test "pause / resume / reset share the flush dispatch shape" {
  ferment_start_project
  local sel="--label-selector io.mutagen.project=${FERMENT_TEST_PROJECT_ID}"

  run_ferment pause
  [[ "$(last_call)" == "sync pause $sel" ]]

  run_ferment resume
  [[ "$(last_call)" == "sync resume $sel" ]]

  run_ferment reset
  [[ "$(last_call)" == "sync reset $sel" ]]
}

@test "f and sync are aliases of flush" {
  ferment_start_project
  local sel="--label-selector io.mutagen.project=${FERMENT_TEST_PROJECT_ID}"

  run_ferment f
  [[ "$(last_call)" == "sync flush $sel" ]]

  run_ferment sync
  [[ "$(last_call)" == "sync flush $sel" ]]
}

@test "up requires a project file" {
  run_ferment up
  [ "$status" -ne 0 ]
  [[ "$output" == *"no project file"* ]]
}

@test "up relies on mutagen auto-discovery (no --project-file)" {
  : > mutagen.yml
  run_ferment up
  [ "$status" -eq 0 ]
  grep -q "^project start$" "$STUB_MUTAGEN_LOG"
}

@test "up after init starts via auto-discovery" {
  run_ferment init demo
  [ "$status" -eq 0 ]

  run_ferment up
  [ "$status" -eq 0 ]
  grep -q "^project start$" "$STUB_MUTAGEN_LOG"
}

@test "up blocks when SSH pre-flight fails (non-interactive)" {
  run_ferment init demo
  [ "$status" -eq 0 ]

  STUB_SSH_EXITCODE=1 run_ferment up
  [ "$status" -ne 0 ]
  [[ "$output" == *"is not ready"* ]]
}

@test "down delegates to terminate (auto-discovery, no flag)" {
  run_ferment down
  [ "$status" -eq 0 ]
  grep -q "^project terminate$" "$STUB_MUTAGEN_LOG"
}

@test "why forwards --long and any extra args" {
  run_ferment why my-session
  [ "$status" -eq 0 ]
  [[ "$(last_call)" == "sync list --long my-session" ]]
}

@test "why with no args scopes to the current project" {
  ferment_start_project
  run_ferment why
  [ "$status" -eq 0 ]
  [[ "$(last_call)" == "sync list --long --label-selector io.mutagen.project=${FERMENT_TEST_PROJECT_ID}" ]]
}

@test "daemon delegates to mutagen daemon status" {
  run_ferment daemon
  [ "$status" -eq 0 ]
  [[ "$(last_call)" == "daemon status" ]]
}
