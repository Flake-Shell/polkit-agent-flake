#!/usr/bin/env bash
set -euo pipefail

runfiles=${RUNFILES_DIR:-"$0.runfiles"}
lupdate="$runfiles/$1"
shift
cd "${BUILD_WORKSPACE_DIRECTORY:?Run this command with bazel run}"
exec "$lupdate" "$@" -ts translations/polkit-agent-flake*.ts
