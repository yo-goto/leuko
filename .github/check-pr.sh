#!/usr/bin/env bash
set -euo pipefail
base=$(git rev-parse --verify --end-of-options "${1}^{commit}")
manifest=$(git ls-tree --name-only "$base" -- package.blood)
if [[ -z "$manifest" ]]; then
    echo "No package.blood at $base. Only full verification applies."
    exit 0
fi
blood run -- check-diff "$base"
