#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage: opskit-toolbox [command...]
Clones the repo mounted at TOOLBOX_REPO (default /repo) into TOOLBOX_WORK (default /opskit-work),
checks out TOOLBOX_REF (default HEAD; refs/toolbox/* are fetched so a snapshot commit resolves)
and runs the command there. Default command: opskit/bin/check --quick
USAGE
}

if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
  usage
  exit 0
fi

src="${TOOLBOX_REPO:-/repo}"
ref="${TOOLBOX_REF:-HEAD}"
base="${TOOLBOX_WORK:-/opskit-work}"
mkdir -p "$base"
work="$(mktemp -d "${base}/run.XXXXXX")"
trap 'rm -rf "$work"' EXIT
export TMPDIR="${work}/tmp"
mkdir -p "$TMPDIR"

git clone -q --no-checkout --no-hardlinks "$src" "${work}/repo"
cd "${work}/repo"
if [ "$ref" != "HEAD" ]; then
  git fetch -q "$src" '+refs/toolbox/*:refs/toolbox/*'
fi
git checkout -q --detach "$ref"

if [ "$#" -eq 0 ]; then
  set -- opskit/bin/check --quick
fi
"$@"
