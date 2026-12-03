#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: scripts/check.sh [<path to dache-plugin>]

Validates every manifest, runs the fixture tests and builds the index unsigned. Needs Java 17+.
Without a path, downloads the CLI named in CLI_VERSION.

Options:
  -h, --help           show this help
EOF
  exit "${1:-0}"
}
case "${1:-}" in -h|--help) usage ;; -*) echo "unknown option: $1" >&2; usage 1 ;; esac
[ $# -le 1 ] || usage 1

cd "$(dirname "$0")/.."

command -v java >/dev/null || { echo "error: Java 17 or newer is needed to run the checks" >&2; exit 1; }
cli="${1:-$(scripts/fetch-cli.sh)}"

"$cli" validate plugins/*/manifest.json

for plugin in plugins/*/; do
  plugin="${plugin%/}"
  [ -d "$plugin/tests/responses" ] || continue

  settings=()
  if [ -f "$plugin/tests/settings" ]; then
    while IFS= read -r line; do
      [ -n "$line" ] && settings+=(--setting "$line")
    done <"$plugin/tests/settings"
  fi

  echo "== $plugin tests"
  "$cli" test "$plugin/manifest.json" --fixtures "$plugin/tests/responses" "${settings[@]}"
done

"$cli" index . --out "${RUNNER_TEMP:-/tmp}/dache-index-check"
