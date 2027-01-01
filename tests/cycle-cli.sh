#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
blood build -o "$tmp/guard"
mkdir "$tmp/repo"
cp -R package.blood package.lock adapters cli core tests "$tmp/repo/"
sed '/"allow": \[/a\
    {"source": "core/graph", "targets": ["core/identity"]},
' guard.json > "$tmp/repo/guard.json"
sed '/"cycles":/d' "$tmp/repo/guard.json" > "$tmp/legacy.json"
cd "$tmp/repo"
git init -q
git add .
git -c user.name=Test -c user.email=test@example.invalid commit -qm baseline
blood map --deps --json > "$tmp/base.json"
cat > core/graph/probe.blood <<'BLOOD'
namespace guard.core.graph
pub fn probe(pair: guard.core.identity.Pair) -> bool { true }
BLOOD
blood map --deps --json > "$tmp/head.json"

expect_cycle() {
    local code=0
    "$tmp/guard" "$@" > "$tmp/result" || code=$?
    test "$code" = 1
    grep -Fx 'Cycle: core/graph, core/identity' "$tmp/result"
    grep -Fx 'Cycle groups: 1' "$tmp/result"
    grep -F 'dependencies, 0 violations' "$tmp/result"
}

"$tmp/guard" check --policy "$tmp/legacy.json" < "$tmp/head.json"
expect_cycle check < "$tmp/head.json"
expect_cycle check-new "$tmp/base.json" < "$tmp/head.json"
expect_cycle check-diff HEAD
"$tmp/guard" check-new "$tmp/head.json" < "$tmp/head.json" | grep -Fx 'Cycle groups: 0'
git add core/graph/probe.blood
git -c user.name=Test -c user.email=test@example.invalid commit -qm cycle
"$tmp/guard" check-diff HEAD | grep -Fx 'Cycle groups: 0'
