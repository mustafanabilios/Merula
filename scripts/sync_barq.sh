#!/bin/bash
# Brings the latest Barq into Merula.
#   scripts/sync_barq.sh [branch, tag or commit]      default: main, which is what Barq has on the App Store or with App Review
# Replaces Packages/BarqKit/Sources/BarqKit/Vendor and Barq's texts in the string catalogue. Merula's own side of it, in
# Packages/BarqKit/Sources/BarqKit/Host and Sahra/Barq, is never touched.
set -euo pipefail
REF="${1:-main}"
REPO="${BARQ_REPO:-https://github.com/mustafanabilios/Barq}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

echo "Getting Barq ($REF)…"
git init -q "$WORK/barq"
git -C "$WORK/barq" fetch -q --depth 1 "$REPO" "$REF"
git -C "$WORK/barq" checkout -q FETCH_HEAD
COMMIT="$(git -C "$WORK/barq" rev-parse HEAD)"
DATE="$(git -C "$WORK/barq" log -1 --format=%cs)"

python3 "$ROOT/scripts/barq/port.py" "$WORK/barq" "$COMMIT" "$DATE"
python3 "$ROOT/scripts/strings.py" check

echo
git -C "$ROOT" status --short
echo
echo "Next: the workflow \"Barq in Merula\", which sends films between Merula and Barq in both directions."
