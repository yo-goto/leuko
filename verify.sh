#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
blood check
blood lint
blood test
blood test --release
blood map --deps --json | blood run -- check
