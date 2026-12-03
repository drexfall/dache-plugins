#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: scripts/publish.sh <path to dache-plugin>

Builds and signs the index, then force-pushes it to the `index` branch. Meant for CI.

Environment:
  DACHE_INDEX_KEY      base64 Ed25519 seed used to sign the index
  GITHUB_TOKEN         token that can push to the repository
  GITHUB_REPOSITORY    owner/repo to push to

Options:
  -h, --help           show this help
EOF
  exit "${1:-0}"
}
case "${1:-}" in -h|--help) usage ;; -*) echo "unknown option: $1" >&2; usage 1 ;; esac
[ $# -eq 1 ] || usage 1
cli="$1"
cd "$(dirname "$0")/.."
out="${RUNNER_TEMP:-/tmp}/dache-index"
rm -rf "$out"

"$cli" index . --out "$out"
"$cli" sign "$out/index.json" --key-env DACHE_INDEX_KEY

cd "$out"
git init -q -b index
git add .
git -c user.name="dache-registry" -c user.email="dache-registry@users.noreply.github.com" \
  commit -q -m "Publish index from ${GITHUB_SHA:-local}"
git push -q --force "https://x-access-token:${GITHUB_TOKEN}@github.com/${GITHUB_REPOSITORY}.git" index

echo "published $(grep -c '"id"' index.json) plugins"
