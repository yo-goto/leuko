#!/usr/bin/env bash
set -euo pipefail
guard=$1
commit=$(git rev-parse --verify --end-of-options "${2}^{commit}")
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/base"
git archive "$commit" | tar -x -C "$tmp/base"
(cd "$tmp/base" && blood map --deps --json) > "$tmp/base.json"
blood map --deps --json | "$guard" check-new "$tmp/base.json" --policy "$3"
