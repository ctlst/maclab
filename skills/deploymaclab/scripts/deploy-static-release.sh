#!/usr/bin/env bash
set -euo pipefail

usage() {
  printf '%s\n' \
    'Usage: deploy-static-release.sh --source DIR --slug SLUG --hostname HOSTNAME [options]' \
    '' \
    'Options:' \
    '  --server HOST        SSH alias (default: deploymac)' \
    '  --remote-base PATH   Release base (default: /Users/Shared/selfhosted/apps)' \
    '  --origin-port PORT   nginx loopback port (default: 8080)' \
    '  --dry-run            Validate and print the resolved target without connecting' \
    '  -h, --help           Show this help'
}

source_dir=''
slug=''
public_hostname=''
server_host='deploymac'
remote_base='/Users/Shared/selfhosted/apps'
origin_port='8080'
dry_run='false'

while (($#)); do
  case "$1" in
    --source) source_dir="${2:-}"; shift 2 ;;
    --slug) slug="${2:-}"; shift 2 ;;
    --hostname) public_hostname="${2:-}"; shift 2 ;;
    --server) server_host="${2:-}"; shift 2 ;;
    --remote-base) remote_base="${2:-}"; shift 2 ;;
    --origin-port) origin_port="${2:-}"; shift 2 ;;
    --dry-run) dry_run='true'; shift ;;
    -h|--help) usage; exit 0 ;;
    *) printf 'Unknown argument: %s\n' "$1" >&2; usage >&2; exit 2 ;;
  esac
done

if [[ -z "$source_dir" || -z "$slug" || -z "$public_hostname" ]]; then
  usage >&2
  exit 2
fi

[[ "$slug" =~ ^[a-z0-9][a-z0-9-]*$ ]] || { printf 'Invalid slug: %s\n' "$slug" >&2; exit 2; }
[[ "$public_hostname" =~ ^[A-Za-z0-9][A-Za-z0-9.-]*$ ]] || { printf 'Invalid hostname: %s\n' "$public_hostname" >&2; exit 2; }
[[ "$server_host" =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]] || { printf 'Invalid SSH host alias: %s\n' "$server_host" >&2; exit 2; }
[[ "$remote_base" =~ ^/[A-Za-z0-9._/-]+$ ]] || { printf 'Invalid remote base: %s\n' "$remote_base" >&2; exit 2; }
[[ "$origin_port" =~ ^[0-9]+$ ]] || { printf 'Invalid origin port: %s\n' "$origin_port" >&2; exit 2; }

source_dir="$(cd "$source_dir" && pwd -P)"
[[ -f "$source_dir/index.html" ]] || { printf 'Missing index.html in %s\n' "$source_dir" >&2; exit 1; }

blocked_file="$(find "$source_dir" -type f \( \
  -name '.env' -o -name '.env.*' -o -name '*.pem' -o -name '*.key' -o \
  -name 'id_rsa' -o -name 'id_ed25519' -o -name '*.p12' -o -name '*.log' \
\) -print -quit)"
if [[ -n "$blocked_file" ]]; then
  printf 'Source contains a blocked file: %s\n' "$blocked_file" >&2
  exit 1
fi

blocked_link="$(find "$source_dir" -type l -print -quit)"
if [[ -n "$blocked_link" ]]; then
  printf 'Source contains a symbolic link: %s\n' "$blocked_link" >&2
  exit 1
fi

release_id="$(date -u +%Y%m%d-%H%M%S)"
remote_root="$remote_base/$slug"
remote_release="$remote_root/releases/$release_id"

printf 'Source: %s\nServer: %s\nPublic URL: https://%s/\nRelease: %s\n' \
  "$source_dir" "$server_host" "$public_hostname" "$remote_release"

if [[ "$dry_run" == 'true' ]]; then
  exit 0
fi

ssh "$server_host" "mkdir -p '$remote_release'"
rsync -az --delete \
  --exclude='.git/' \
  --exclude='.cache/' \
  --exclude='node_modules/' \
  --exclude='.DS_Store' \
  --exclude='.env' \
  --exclude='.env.*' \
  --exclude='*.pem' \
  --exclude='*.key' \
  --exclude='*.p12' \
  --exclude='*.log' \
  "$source_dir/" "$server_host:$remote_release/"

ssh "$server_host" \
  "ln -s '$remote_release' '$remote_root/current.next.$release_id' && mv -h -f '$remote_root/current.next.$release_id' '$remote_root/current'"

ssh "$server_host" \
  "curl -fsSI -H 'Host: $public_hostname' 'http://127.0.0.1:$origin_port/'"
curl -fsSI "https://$public_hostname/"

printf 'Deployment verified: https://%s/\n' "$public_hostname"
