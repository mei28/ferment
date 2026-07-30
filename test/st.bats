#!/usr/bin/env bats
#
# Covers cmd_st's project scoping, template parsing and fall-backs.

load helpers/common

setup()    { ferment_setup; ferment_start_project; }
teardown() { ferment_teardown; }

@test "st renders session rows from the templated output" {
  run_ferment st
  [ "$status" -eq 0 ]
  [[ "$output" == *"NAME"* ]]
  [[ "$output" == *"myproj-code"* ]]
  [[ "$output" == *"myproj-assets"* ]]
  [[ "$output" == *"Watching"* ]]
  [[ "$output" == *"Disconnected"* ]]
}

@test "st rebuilds endpoint URLs from protocol/user/host/path fields" {
  run_ferment st
  [ "$status" -eq 0 ]
  [[ "$output" == *"/home/u/myproj"* ]]
  [[ "$output" == *"user@host:/srv/p"* ]]
}

@test "st scopes the sync list to the current project's label" {
  run_ferment st
  [ "$status" -eq 0 ]
  grep -q -- "--label-selector io.mutagen.project=${FERMENT_TEST_PROJECT_ID}" "$STUB_MUTAGEN_LOG"
}

@test "st surfaces conflict count from template" {
  run_ferment st
  [ "$status" -eq 0 ]
  # myproj-assets has 1 conflict in the canned output
  [[ "$output" == *"1"* ]]
}

@test "st warns when there are no sessions" {
  STUB_MUTAGEN_MODE=empty run_ferment st
  [ "$status" -eq 0 ]
  [[ "$output" == *"no sync sessions"* ]]
}

@test "st falls back when --template isn't supported" {
  STUB_MUTAGEN_MODE=unsupported run_ferment st
  [ "$status" -eq 0 ]
  [[ "$output" == *"falling back to raw output"* ]]
  [[ "$output" == *"myproj-code"* ]]
}

@test "status / ls / list are aliases of st" {
  for alias in status ls list; do
    run_ferment "$alias"
    [ "$status" -eq 0 ]
    [[ "$output" == *"myproj-code"* ]]
  done
}

@test "st warns and exits when there is no project file" {
  rm -f mutagen.yml mutagen.yml.lock
  run_ferment st
  [ "$status" -ne 0 ]
  [[ "$output" == *"no project file"* ]]
}

@test "st reports the project is not started when there is no lock file" {
  rm -f mutagen.yml.lock
  run_ferment st
  [ "$status" -eq 0 ]
  [[ "$output" == *"not started"* ]]
}
