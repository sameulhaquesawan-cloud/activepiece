#!/usr/bin/env bats

load helpers/common

setup() {
  T="$(mktemp -d)"
  SRC="${T}/src"
  git init -q "$SRC"
  git -C "$SRC" config user.email t@example.com
  git -C "$SRC" config user.name t
  printf 'one\n' > "${SRC}/f"
  git -C "$SRC" add f
  git -C "$SRC" commit -q -m one
  FIRST="$(git -C "$SRC" rev-parse HEAD)"
  printf 'two\n' > "${SRC}/f"
  git -C "$SRC" commit -q -am two
  SECOND="$(git -C "$SRC" rev-parse HEAD)"
  export TOOLBOX_REPO="$SRC" TOOLBOX_WORK="${T}/work"
  RUN="${OPSKIT_ROOT}/toolbox/run.sh"
}

teardown() {
  rm -rf "$T"
}

@test "toolbox runs the command on HEAD when no ref is given" {
  unset TOOLBOX_REF
  run "$RUN" git rev-parse HEAD
  [ "$status" -eq 0 ]
  [ "$output" = "$SECOND" ]
}

@test "toolbox ignores a leftover snapshot ref unless it is asked for" {
  git -C "$SRC" update-ref refs/toolbox/wip "$FIRST"
  unset TOOLBOX_REF
  run "$RUN" git rev-parse HEAD
  [ "$output" = "$SECOND" ]
  TOOLBOX_REF="$FIRST" run "$RUN" git rev-parse HEAD
  [ "$status" -eq 0 ]
  [ "$output" = "$FIRST" ]
}

@test "toolbox fails when the requested snapshot does not exist" {
  TOOLBOX_REF=0123456789012345678901234567890123456789 run "$RUN" true
  [ "$status" -ne 0 ]
}

@test "toolbox passes the command's exit code through and cleans its work folder" {
  unset TOOLBOX_REF
  run "$RUN" sh -c 'exit 7'
  [ "$status" -eq 7 ]
  [ -z "$(ls -A "${T}/work")" ]
}

@test "toolbox --help prints usage" {
  run "$RUN" --help
  [ "$status" -eq 0 ]
  [[ "$output" == *"TOOLBOX_REF"* ]]
}
