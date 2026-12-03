#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: scripts/fetch-cli.sh

Downloads the dache-plugin CLI named in CLI_VERSION (cached after the first run) and prints its launcher path.

Options:
  -h, --help           show this help
EOF
  exit "${1:-0}"
}
case "${1:-}" in -h|--help) usage ;; "") ;; *) echo "unknown argument: $1" >&2; usage 1 ;; esac

version="$(cat "$(dirname "$0")/../CLI_VERSION")"
cache="${RUNNER_TEMP:-${XDG_CACHE_HOME:-$HOME/.cache}}/dache-plugin"
release="dache-plugin-$version"
launcher="$cache/$release/bin/dache-plugin"

if [ ! -x "$launcher" ]; then
  echo "Downloading dache-plugin $version..." >&2
  mkdir -p "$cache"
  tmp="$(mktemp -d "$cache/download.XXXXXX")"
  trap 'rm -rf "$tmp"' EXIT

  curl -fsSL -o "$tmp/cli.zip" \
    "https://github.com/drexfall/dache-plugins/releases/download/cli-$version/$release.zip"
  unzip -q "$tmp/cli.zip" -d "$tmp"
  rm -rf "$cache/$release"
  mv "$tmp/$release" "$cache/"
fi

echo "$launcher"
