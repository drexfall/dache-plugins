#!/usr/bin/env bash
# Builds and signs the index, then replaces the `index` branch with it. Needs DACHE_INDEX_KEY (the base64 Ed25519
# seed) and a token that may push. Usage: scripts/publish.sh <path to dache-plugin>
set -euo pipefail
cli="$1"
cd "$(dirname "$0")/.."
: "${GITHUB_TOKEN:?needs a token that may push}" "${GITHUB_REPOSITORY:?needs owner/repo}"
remote="https://github.com/${GITHUB_REPOSITORY}.git"
# The token goes in a header, not the remote URL, so git can't echo it back in an error.
auth="AUTHORIZATION: basic $(printf 'x-access-token:%s' "$GITHUB_TOKEN" | base64 -w0)"
authed_git() { git -c http.https://github.com/.extraheader="$auth" "$@"; }

# Re-running an old Publish run would sign its older plugins with a newer serial, and apps would accept that as
# an update. Only publish the commit that is main right now.
if [ -n "${GITHUB_SHA:-}" ]; then
  head="$(authed_git ls-remote "$remote" refs/heads/main | cut -f1)"
  if [ "$head" != "$GITHUB_SHA" ]; then
    echo "main is at ${head:-nothing}, not $GITHUB_SHA; leaving the index as it is" >&2
    exit 0
  fi
fi

out="${RUNNER_TEMP:-/tmp}/dache-index"
rm -rf "$out"

"$cli" index . --out "$out"
"$cli" sign "$out/index.json" --key-env DACHE_INDEX_KEY

cd "$out"
git init -q -b index
git add .
git -c user.name="dache-registry" -c user.email="dache-registry@users.noreply.github.com" \
  commit -q -m "Publish index from ${GITHUB_SHA:-local}"
authed_git push -q --force "$remote" index
echo "published $(grep -c '"id"' index.json) plugins"
