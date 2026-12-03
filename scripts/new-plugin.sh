#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

usage() {
  cat <<'EOF'
Usage: scripts/new-plugin.sh [<id>] [options]

Scaffolds plugins/<id>/manifest.json with a schema-valid skeleton to fill in. Prompts for anything not passed as a
flag (when run in a terminal); otherwise uses defaults.

Options:
  --name <name>        display name (default: id, title-cased)
  --host <host>        API host, repeatable or comma-separated (default: api.<id>.com)
  --auth <auth>        bearer | header:<Name>[:<prefix>] | query:<name> (default: bearer)
  --cap <caps>         capability, repeatable or comma-separated (default: SERVICES)
                       SITES DEPLOYMENTS DOMAINS DNS CI SERVERS WORKERS MONITORS SERVICES BILLING
  --self-hosted        plugin talks to a user's own server (host becomes self.hosted)
  --minimal            only the keys the schema requires
  -y, --yes            never prompt
  -h, --help           show this help

Example:
  scripts/new-plugin.sh my-provider --name "My Provider" --host api.my-provider.com --auth bearer --cap SERVERS,DNS
EOF
  exit "${1:-0}"
}

# capability | resource kind | page id | page title | fields the schema requires
CAPABILITIES="\
SITES|site|sites|Sites|nativeId name primaryUrl
DEPLOYMENTS|site|sites|Sites|nativeId name primaryUrl
DOMAINS|domain|domains|Domains|nativeId name
DNS|dnsRecord|dns-records|DNS records|nativeId zoneName type name content
CI|ciRun|ci-runs|CI runs|nativeId repoFullName repoUrl workflowName branch status createdAt
SERVERS|server|servers|Servers|nativeId name region status
WORKERS|worker|workers|Workers|nativeId name
MONITORS|monitor|monitors|Monitors|nativeId name url status
SERVICES|service|services|Services|nativeId name
BILLING|billing|billing|Billing|currency monthToDateUsage accountBalance"
ALL_CAPS="$(cut -d'|' -f1 <<<"$CAPABILITIES" | xargs)"

die() { echo "error: $*" >&2; exit 1; }
contains() { local x="$1"; shift; case " $* " in *" $x "*) return 0 ;; esac; return 1; }
trim() { local s="$1"; s="${s#"${s%%[![:space:]]*}"}"; printf '%s' "${s%"${s##*[![:space:]]}"}"; }
title_case() { awk -F- '{ for (i = 1; i <= NF; i++) $i = toupper(substr($i, 1, 1)) substr($i, 2) } 1' OFS=' ' <<<"$1"; }
json_str() { local s="${1//\\/\\\\}"; s="${s//\"/\\\"}"; printf '"%s"' "$s"; }
json_array() { local out="" s; for s in "$@"; do out+="${out:+, }$(json_str "$s")"; done; printf '[%s]' "$out"; }
join_lines() { local out="" s; for s in "$@"; do out+="${out:+,$'\n'}$s"; done; printf '%s' "$out"; }

id="" name="" hosts_in="" auth="" caps_in="" self_hosted="" minimal=0 yes=0
while [ $# -gt 0 ]; do
  case "$1" in
    --name) name="${2:?--name needs a value}"; shift 2 ;;
    --host) hosts_in="${hosts_in:+$hosts_in,}${2:?--host needs a value}"; shift 2 ;;
    --auth) auth="${2:?--auth needs a value}"; shift 2 ;;
    --cap) caps_in="${caps_in:+$caps_in,}${2:?--cap needs a value}"; shift 2 ;;
    --self-hosted) self_hosted=1; shift ;;
    --minimal) minimal=1; shift ;;
    -y|--yes) yes=1; shift ;;
    -h|--help) usage ;;
    -*) echo "unknown option: $1" >&2; usage 1 ;;
    *) [ -z "$id" ] || die "unexpected argument: $1"; id="$1"; shift ;;
  esac
done

interactive=0
[ "$yes" -eq 0 ] && [ -t 0 ] && interactive=1

# ask <var> <prompt> <default>
ask() {
  local var="$1" prompt="$2" def="$3" reply=""
  [ -z "${!var}" ] || return 0
  [ "$interactive" -eq 0 ] || read -r -p "$prompt${def:+ [$def]}: " reply
  printf -v "$var" '%s' "${reply:-$def}"
}

ask id "Plugin id (lowercase, e.g. my-provider)" ""
[ -n "$id" ] || die "plugin id is required"
[[ "$id" =~ ^[a-z0-9][a-z0-9-]*$ ]] || die "id must match ^[a-z0-9][a-z0-9-]*\$ (got '$id')"
dir="plugins/$id"
[ ! -e "$dir" ] || die "$dir already exists"

ask name "Display name" "$(title_case "$id")"

if [ -z "$self_hosted" ]; then
  self_hosted=0
  if [ "$interactive" -eq 1 ] && [ -z "$hosts_in" ]; then
    read -r -p "Self-hosted (user runs their own server)? [y/N]: " reply
    case "$reply" in [yY]*) self_hosted=1 ;; esac
  fi
fi

hosts=()
if [ "$self_hosted" -eq 1 ]; then
  [ -z "$hosts_in" ] || echo "note: --host ignored for a self-hosted plugin; using self.hosted" >&2
  hosts=("self.hosted")
else
  ask hosts_in "API host(s), comma-separated" "api.$id.com"
  IFS=',' read -r -a raw <<<"$hosts_in"
  for h in "${raw[@]}"; do
    h="$(trim "$h")"; h="${h#http://}"; h="${h#https://}"; h="${h%%/*}"
    [ -n "$h" ] || continue
    [[ "$h" =~ ^[A-Za-z0-9.-]+(:[0-9]+)?$ ]] || die "not a host: '$h'"
    hosts+=("$h")
  done
  [ "${#hosts[@]}" -gt 0 ] || die "at least one host is required"
fi
host="${hosts[0]}"

ask auth "Auth (bearer | header:<Name>[:<prefix>] | query:<name>)" "bearer"
IFS=':' read -r auth_type auth_name auth_prefix <<<"$auth"
case "$auth_type" in
  bearer)
    auth_json='{ "type": "bearer" }' ;;
  header)
    [ -n "$auth_name" ] || die "header auth needs a name, e.g. header:X-API-Key"
    auth_json="{ \"type\": \"header\", \"name\": $(json_str "$auth_name")${auth_prefix:+, \"prefix\": $(json_str "$auth_prefix")} }" ;;
  query)
    [ -n "$auth_name" ] || die "query auth needs a parameter name, e.g. query:api_key"
    auth_json="{ \"type\": \"query\", \"name\": $(json_str "$auth_name") }" ;;
  *)
    die "unknown auth '$auth' (bearer | header:<Name>[:<prefix>] | query:<name>)" ;;
esac

ask caps_in "Capabilities, comma-separated ($ALL_CAPS)" "SERVICES"
caps=() kinds=() resources=() pages=()
IFS=',' read -r -a raw <<<"$(tr '[:lower:]' '[:upper:]' <<<"$caps_in" | tr ' ' ',')"
for cap in "${raw[@]}"; do
  [ -n "$cap" ] || continue
  contains "$cap" $ALL_CAPS || die "unknown capability '$cap' (one of: $ALL_CAPS)"
  contains "$cap" "${caps[@]:-}" && continue
  caps+=("$cap")

  IFS='|' read -r _ kind page title fields <<<"$(grep "^$cap|" <<<"$CAPABILITIES")"
  contains "$kind" "${kinds[@]:-}" && continue
  kinds+=("$kind")

  field_lines=()
  for f in $fields; do
    case "$f" in nativeId) v=id ;; name) v=name ;; *) v=TODO ;; esac
    field_lines+=("        \"$f\": \"$v\"")
  done
  resource="    {
      \"kind\": \"$kind\",
      \"request\": { \"url\": $(json_str "https://$host/TODO") },"
  [ "$kind" = billing ] || resource+=$'\n      "items": "TODO",'
  [ "$kind" != service ] || [ "$minimal" -eq 1 ] || resource+=$'\n      "service": { "id": "TODO", "label": "TODO" },'
  resource+="
      \"fields\": {
$(join_lines "${field_lines[@]}")
      }
    }"
  resources+=("$resource")
  pages+=("    { \"id\": \"$page\", \"title\": \"$title\", \"resources\": [\"$kind\"] }")
done
[ "${#caps[@]}" -gt 0 ] || die "at least one capability is required"

STATUS='{
    "url": "https://TODO/api/v2/summary.json",
    "pageUrl": "https://TODO",
    "indicator": "status.indicator",
    "description": "status.description",
    "levelMap": { "none": "OPERATIONAL", "minor": "DEGRADED", "major": "PARTIAL_OUTAGE", "critical": "MAJOR_OUTAGE", "maintenance": "MAINTENANCE" },
    "components": {
      "items": "components",
      "fields": { "id": "id", "name": "name", "status": "status", "parent": "group_id" },
      "statusMap": {
        "operational": "OPERATIONAL",
        "degraded_performance": "DEGRADED",
        "partial_outage": "PARTIAL_OUTAGE",
        "major_outage": "MAJOR_OUTAGE",
        "under_maintenance": "MAINTENANCE"
      }
    },
    "incidents": {
      "items": "incidents",
      "fields": { "name": "name", "status": "status", "impact": "impact", "updatedAt": "updated_at | date", "url": "shortlink" },
      "statusMap": { "none": "OPERATIONAL", "minor": "DEGRADED", "major": "PARTIAL_OUTAGE", "critical": "MAJOR_OUTAGE", "maintenance": "MAINTENANCE" }
    }
  }'

members=()
add() { members+=("  $(json_str "$1"): $2"); }

add '$schema' '"https://raw.githubusercontent.com/drexfall/dache/main/schema/manifest.schema.json"'
add manifestVersion 1
add id "$(json_str "$id")"
add name "$(json_str "$name")"
add version '"1.0.0"'
if [ "$minimal" -eq 0 ]; then
  add publisher '"TODO"'
  if [ "$self_hosted" -eq 1 ]; then
    add dashboardUrl '"https://self.hosted"'
    add tokenUrl '"https://self.hosted/TODO"'
  else
    add dashboardUrl '"https://TODO"'
    add tokenUrl '"https://TODO"'
  fi
  add tokenHelp '"TODO: which token to create and the least scopes it needs."'
fi
[ "$self_hosted" -eq 0 ] || add selfHosted "{ \"label\": $(json_str "$name server"), \"hint\": $(json_str "$id.example.com, or 192.168.1.20:8080") }"
add hosts "$(json_array "${hosts[@]}")"
add auth "$auth_json"
[ "$minimal" -eq 1 ] || add settings '[]'
add capabilities "$(json_array "${caps[@]}")"
[ "$minimal" -eq 1 ] || add limits '{ "requestsPerMinute": 60 }'
add validate "{
    \"request\": { \"url\": $(json_str "https://$host/TODO") },
    \"displayName\": $(json_str "TODO | default:$name")
  }"
add resources "[
$(join_lines "${resources[@]}")
  ]"
if [ "$minimal" -eq 0 ]; then
  add actions '[]'
  add pages "[
$(join_lines "${pages[@]}")
  ]"
  [ "$self_hosted" -eq 1 ] || add status "$STATUS"
fi

mkdir -p "$dir"
printf '{\n%s\n}\n' "$(join_lines "${members[@]}")" >"$dir/manifest.json"

echo "Scaffold complete: $dir/manifest.json"
