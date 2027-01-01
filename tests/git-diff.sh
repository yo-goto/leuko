#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
check_pr="$PWD/.github/check-pr.sh"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
blood build -o "$tmp/guard"
mkdir "$tmp/repo"
cp -R guard.json package.blood package.lock adapters cli core tests "$tmp/repo/"
cd "$tmp/repo"
git init -q
git -c user.name=Test -c user.email=test@example.invalid commit --allow-empty -qm initial
"$check_pr" HEAD | grep -F "No package.blood"
if "$check_pr" missing-ref > "$tmp/result" 2>&1; then exit 1; fi
git add .
git -c user.name=Test -c user.email=test@example.invalid commit -qm baseline
"$check_pr" HEAD | grep -Fx "Checked 0 dependencies, 0 violations"
"$tmp/guard" check-diff HEAD | grep -Fx 'Checked 0 dependencies, 0 violations'
cat > core/graph/probe.blood <<'BLOOD'
namespace guard.core.graph
pub fn probe(pair: guard.core.identity.Pair) -> bool { true }
BLOOD
status=0
"$tmp/guard" check-diff HEAD > "$tmp/result" || status=$?
test "$status" = 1
grep -Fx 'Forbidden: core/graph -> core/identity' "$tmp/result"
grep -Fx 'Checked 1 dependencies, 1 violations' "$tmp/result"
if "$tmp/guard" check-diff missing-ref > "$tmp/result" 2>&1; then exit 1; fi
grep -q 'fatal:' "$tmp/result"

policy="$tmp/custom policy.json"
echo '{"allow":[{"source":"core/graph","targets":["core/identity"]}]}' > "$policy"
"$tmp/guard" check-diff HEAD --policy "$policy" | grep -Fx 'Checked 1 dependencies, 0 violations'
echo '{"deps_total":1,"skipped":0,"deps":[{"from":"core/graph","to":"core/identity","count":1}]}' > "$tmp/head.json"
echo '{"deps_total":1,"skipped":0,"deps":[{"from":"core/identity","to":"core/graph","count":1}]}' > "$tmp/base.json"
"$tmp/guard" check --policy "$policy" < "$tmp/head.json" | grep -Fx 'Checked 1 dependencies, 0 violations'
"$tmp/guard" check-new "$tmp/base.json" --policy "$policy" < "$tmp/head.json" | grep -Fx 'Checked 1 dependencies, 0 violations'
if "$tmp/guard" check --policy "$policy" < "$tmp/base.json" > "$tmp/result"; then exit 1; fi
grep -Fx 'Forbidden: core/identity -> core/graph' "$tmp/result"
for invalid in '{}' '{"allow":[{"source":"../bad","targets":["b"]}]}' '{"allow":[{"source":"a","targets":[".."]}]}'; do
    echo "$invalid" > "$policy"
    if "$tmp/guard" check --policy "$policy" < "$tmp/base.json" > "$tmp/result" 2>&1; then exit 1; fi
    grep -Eq 'Bad|InvalidPath' "$tmp/result"
done
if "$tmp/guard" check --policy "$tmp/missing" < "$tmp/base.json" > "$tmp/result" 2>&1; then exit 1; fi
