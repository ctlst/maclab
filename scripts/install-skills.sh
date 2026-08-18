#!/usr/bin/env bash
set -euo pipefail

usage() {
  printf '%s\n' \
    'Usage: install-skills.sh [--destination DIR] [--force]' \
    '' \
    'Installs the Maclab Agent Skills for Codex.' \
    'Default destination: ${CODEX_HOME:-$HOME/.codex}/skills' \
    '' \
    'Options:' \
    '  --destination DIR  Install into a different skills directory' \
    '  --force            Replace an existing Maclab skill of the same name' \
    '  -h, --help         Show this help'
}

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
repo_root="$(cd "$script_dir/.." && pwd -P)"
destination="${CODEX_HOME:-$HOME/.codex}/skills"
force='false'

while (($#)); do
  case "$1" in
    --destination) destination="${2:-}"; shift 2 ;;
    --force) force='true'; shift ;;
    -h|--help) usage; exit 0 ;;
    *) printf 'Unknown argument: %s\n' "$1" >&2; usage >&2; exit 2 ;;
  esac
done

[[ -n "$destination" ]] || { printf 'Destination cannot be empty.\n' >&2; exit 2; }
mkdir -p "$destination"

skills=(installmaclab operatemaclab deploymaclab)

for skill_name in "${skills[@]}"; do
  source_dir="$repo_root/skills/$skill_name"
  target_dir="$destination/$skill_name"

  [[ -f "$source_dir/SKILL.md" ]] || {
    printf 'Missing source skill: %s\n' "$source_dir" >&2
    exit 1
  }

  if [[ -e "$target_dir" && "$force" != 'true' ]]; then
    printf 'Already exists: %s (use --force to replace Maclab skills)\n' "$target_dir" >&2
    exit 1
  fi
done

for skill_name in "${skills[@]}"; do
  source_dir="$repo_root/skills/$skill_name"
  target_dir="$destination/$skill_name"

  if [[ -e "$target_dir" ]]; then
    backup_dir="$target_dir.backup.$(date -u +%Y%m%d-%H%M%S)"
    mv "$target_dir" "$backup_dir"
    printf 'Backed up: %s\n' "$backup_dir"
  fi

  cp -R "$source_dir" "$target_dir"
  printf 'Installed: %s\n' "$target_dir"
done

printf '%s\n' 'Start a new Codex task, then invoke $installmaclab.'
