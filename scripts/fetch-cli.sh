#!/usr/bin/env bash
# Downloads the plugin-cli release named in CLI_VERSION, checks it against the SHA-256 in CLI_SHA256 and prints
# the path of its launcher. The publish job runs this launcher with the signing key, so a release asset that was
# replaced after the fact must not run.
set -euo pipefail
root="$(dirname "$0")/.."
version="$(tr -d '[:space:]' < "$root/CLI_VERSION")"
expected="$(tr -d '[:space:]' < "$root/CLI_SHA256")"
case "$version" in
  *[!0-9.]* | "") echo "CLI_VERSION is not a version: $version" >&2; exit 1 ;;
esac
dir="${RUNNER_TEMP:-/tmp}/dache-plugin"
zip="$dir/dache-plugin-$version.zip"
rm -rf "$dir" && mkdir -p "$dir"
gh release download "cli-$version" --pattern "dache-plugin-$version.zip" --dir "$dir" >&2
actual="$(sha256sum "$zip" | cut -d' ' -f1)"
if [ "$actual" != "$expected" ]; then
  echo "dache-plugin-$version.zip has SHA-256 $actual, CLI_SHA256 says $expected" >&2
  exit 1
fi
unzip -q "$zip" -d "$dir"
echo "$dir/dache-plugin-$version/bin/dache-plugin"
