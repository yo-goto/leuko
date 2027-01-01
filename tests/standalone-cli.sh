#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
leuko="$tmp/external leuko"
blood build -o "$leuko"
mkdir "$tmp/package root" "$tmp/scratch"
cd "$tmp/package root"
git init -q
git -c user.name=Test -c user.email=test@example.invalid commit --allow-empty -qm empty
mkdir app shared domain cli policies
cat > package.blood <<'BLOOD'
Package {
    name: "sample"
    version: "0.1.0"
    entry: "sample.app.main"
}
BLOOD
echo 'namespace sample.app
pub fn main() -> u8 { sample.shared.zero() }' > app/main.blood
echo 'namespace sample.shared
pub fn zero() -> u8 { 0 }' > shared/zero.blood
echo 'namespace sample.domain
pub fn value() -> u8 { 1 }' > domain/value.blood
echo '{"allow":[{"source":"app","targets":["shared"]}]}' > leuko.json
policy="policies/custom policy.json"
echo '{"allow":[{"source":"app","targets":["domain","shared"]}]}' > "$policy"
export marker="$tmp/executed"
echo 'touch "$marker"' > cli/check-diff.sh
chmod +x cli/check-diff.sh
blood map --deps --json > "$tmp/base.json"
git add .
git -c user.name=Test -c user.email=test@example.invalid commit -qm baseline

snapshot() {
    git worktree list --porcelain
    git status --porcelain -uall
    git diff --cached
    find . -name .git -prune -o -type f -exec cksum {} + | sort
}

run_leuko() {
    local expected=$1 code=0
    shift
    snapshot > "$tmp/before"
    TMPDIR="$tmp/scratch" "$leuko" "$@" > "$tmp/result" 2>&1 || code=$?
    cat "$tmp/result"
    snapshot > "$tmp/after"
    diff -u "$tmp/before" "$tmp/after"
    test ! -e "$marker"
    test -z "$(ls -A "$tmp/scratch")"
    if [[ $expected == error ]]; then
        test "$code" -ne 0
    else
        test "$code" -eq "$expected"
    fi
}

run_leuko 0 check-diff HEAD
grep -Fx 'Checked 0 dependencies, 0 violations' "$tmp/result"
echo 'namespace sample.app
pub fn main() -> u8 { sample.shared.zero() + sample.domain.value() }' > app/main.blood
blood map --deps --json > "$tmp/head.json"

check_policies() {
    run_leuko 1 "$@" < "$tmp/head.json"
    grep -Fx 'Forbidden: app -> domain' "$tmp/result"
    run_leuko 0 "$@" --policy "$policy" < "$tmp/head.json"
    grep -F 'dependencies, 0 violations' "$tmp/result"
}

check_policies check
check_policies check-new "$tmp/base.json"
check_policies check-diff HEAD
run_leuko error check-diff missing-ref
run_leuko error check-diff HEAD^
mv package.blood "$tmp/manifest"
run_leuko error check-diff HEAD
