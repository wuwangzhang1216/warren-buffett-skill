#!/usr/bin/env bash
# Offline installer. Compatible with macOS Bash 3.2 and newer Bash releases.
# Bash 3.2 treats some empty-array expansions as unset under nounset.
set -eo pipefail

SKILL_NAME=warren-buffett
PACKAGE_DIR="$(cd -P -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PAYLOAD_DIR="$PACKAGE_DIR/$SKILL_NAME"
target=both
project_dir=
codex_dir=
claude_dir=
dry_run=0
active_stage=
active_backup=
active_destination=

usage() {
  cat <<'USAGE'
Warren Buffett Skill - offline installer

Usage: bash install.sh [options]
  --target codex|claude|both   Products to install into (default: both)
  --project DIRECTORY        Install only into this existing project directory
  --codex-dir DIRECTORY      Override the Codex skills parent directory
  --claude-dir DIRECTORY     Override the Claude Code skills parent directory
  --dry-run                  Verify the package and show paths without installing
  --help                     Show this help

Personal defaults:
  ~/.agents/skills/warren-buffett
  ~/.claude/skills/warren-buffett
Project defaults:
  DIRECTORY/.agents/skills/warren-buffett
  DIRECTORY/.claude/skills/warren-buffett

Existing same-named skills are backed up outside the scanned skills directory.
No administrator privileges, network access, or Python are needed to install.
USAGE
}

die() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

cleanup() {
  local code=$?
  trap - EXIT
  if [[ -n "$active_backup" && -e "$active_backup" && ! -e "$active_destination" && ! -L "$active_destination" ]]; then
    if mv -- "$active_backup" "$active_destination"; then
      printf 'Restored previous installation: %s\n' "$active_destination" >&2
    else
      printf 'Previous installation remains recoverable at: %s\n' "$active_backup" >&2
    fi
  fi
  if [[ -n "$active_stage" && -d "$active_stage" && ! -L "$active_stage" ]]; then
    rm -rf -- "$active_stage"
  fi
  exit "$code"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

need_value() { [[ $# -ge 2 && -n "$2" ]] || die "Option $1 requires a value."; }
while [[ $# -gt 0 ]]; do
  case "$1" in
    --target) need_value "$@"; target=$2; shift 2 ;;
    --project) need_value "$@"; project_dir=$2; shift 2 ;;
    --codex-dir) need_value "$@"; codex_dir=$2; shift 2 ;;
    --claude-dir) need_value "$@"; claude_dir=$2; shift 2 ;;
    --dry-run) dry_run=1; shift ;;
    --help|-h) usage; exit 0 ;;
    *) die "Unknown option: $1. Use --help." ;;
  esac
done
case "$target" in codex|claude|both) ;; *) die '--target must be codex, claude, or both.' ;; esac

# Resolve dot components without following symlinks or requiring realpath/Python.
absolute_path() {
  local input=$1 part result=
  local -a pieces stack
  case "$input" in /*) ;; *) input="$(pwd -P)/$input" ;; esac
  IFS='/' read -r -a pieces <<< "$input"
  stack=()
  for part in "${pieces[@]}"; do
    case "$part" in
      ''|.) ;;
      ..) if [[ ${#stack[@]} -gt 0 ]]; then unset "stack[$((${#stack[@]} - 1))]"; fi ;;
      *) stack[${#stack[@]}]=$part ;;
    esac
  done
  for part in "${stack[@]}"; do result="$result/$part"; done
  printf '%s\n' "${result:-/}"
}

assert_plain_path() {
  local full=$1 piece current=
  local -a parts
  IFS='/' read -r -a parts <<< "$full"
  for piece in "${parts[@]}"; do
    [[ -n "$piece" ]] || continue
    current="$current/$piece"
    [[ ! -L "$current" ]] || die "Destination path contains a symlink: $current. Use its direct physical path."
    if [[ -e "$current" && ! -d "$current" ]]; then
      die "A destination path component is not a directory: $current"
    fi
  done
}

[[ -d "$PAYLOAD_DIR" && ! -L "$PAYLOAD_DIR" && -f "$PAYLOAD_DIR/SKILL.md" ]] || die "Missing regular payload folder: $PAYLOAD_DIR"
[[ -f "$PACKAGE_DIR/SHA256SUMS" && ! -L "$PACKAGE_DIR/SHA256SUMS" ]] || die 'SHA256SUMS is missing. Extract the complete release before installing.'
[[ -z "$(find "$PAYLOAD_DIR" -type l -print -quit)" ]] || die 'The payload contains a symlink; installation stopped.'
[[ -z "$(find "$PAYLOAD_DIR" ! -type f ! -type d -print -quit)" ]] || die 'The payload contains a non-regular file; installation stopped.'

if command -v sha256sum >/dev/null 2>&1; then
  hash_file() { sha256sum -- "$1" | awk '{print $1}'; }
elif command -v shasum >/dev/null 2>&1; then
  hash_file() { shasum -a 256 -- "$1" | awk '{print $1}'; }
else
  die 'SHA-256 verification requires sha256sum (Linux) or shasum (macOS).'
fi

printf 'Verifying release checksums...\n'
manifest_pattern='^([a-fA-F0-9]{64})  (.+)$'
verified_paths=$'\n'
file_count=0
while IFS= read -r line || [[ -n "$line" ]]; do
  [[ -n "$line" ]] || continue
  [[ "$line" =~ $manifest_pattern ]] || die 'Malformed SHA256SUMS entry.'
  expected=${BASH_REMATCH[1]}
  relative=${BASH_REMATCH[2]}
  case "$relative" in /*|*\\*|*:*|*[$'\r\t']*) die "Unsafe manifest path: $relative" ;; esac
  case "/$relative/" in *'/../'*|*'/./'*|*'//'*) die "Unsafe manifest path: $relative" ;; esac
  [[ "$relative" != SHA256SUMS ]] || die 'SHA256SUMS must not hash itself.'
  case "$verified_paths" in *$'\n'"$relative"$'\n'*) die "Duplicate manifest entry: $relative" ;; esac
  file="$PACKAGE_DIR/$relative"
  [[ -f "$file" && ! -L "$file" ]] || die "Manifest file missing or not regular: $relative"
  parent=${file%/*}
  while [[ "$parent" != "$PACKAGE_DIR" ]]; do
    [[ ! -L "$parent" ]] || die "Manifest path contains a symlink: $relative"
    parent=${parent%/*}
  done
  actual=$(hash_file "$file")
  [[ "$actual" == "$expected" ]] || die "Checksum mismatch: $relative. Download or extract the complete release again."
  verified_paths="$verified_paths$relative"$'\n'
  file_count=$((file_count + 1))
done < "$PACKAGE_DIR/SHA256SUMS"
[[ $file_count -gt 0 ]] || die 'SHA256SUMS is empty.'
while IFS= read -r -d '' file; do
  relative=${file#"$PACKAGE_DIR/"}
  case "$verified_paths" in *$'\n'"$relative"$'\n'*) ;; *) die "Payload file is absent from SHA256SUMS: $relative" ;; esac
done < <(find "$PAYLOAD_DIR" -type f -print0)
printf 'Verified %s files.\n' "$file_count"

if [[ -n "$project_dir" ]]; then
  project_dir=$(absolute_path "$project_dir")
  assert_plain_path "$project_dir"
  [[ -d "$project_dir" ]] || die "Project directory does not exist: $project_dir"
  [[ -n "$codex_dir" ]] || codex_dir="$project_dir/.agents/skills"
  [[ -n "$claude_dir" ]] || claude_dir="$project_dir/.claude/skills"
else
  [[ -n "${HOME:-}" ]] || die 'HOME is unset; use --project or set a valid home directory.'
  [[ -n "$codex_dir" ]] || codex_dir="$HOME/.agents/skills"
  [[ -n "$claude_dir" ]] || claude_dir="${CLAUDE_CONFIG_DIR:-$HOME/.claude}/skills"
fi

destinations=()
if [[ "$target" == codex || "$target" == both ]]; then destinations[${#destinations[@]}]="$(absolute_path "$codex_dir")"; fi
if [[ "$target" == claude || "$target" == both ]]; then
  candidate=$(absolute_path "$claude_dir")
  if [[ ${#destinations[@]} -eq 0 || "${destinations[0]}" != "$candidate" ]]; then
    destinations[${#destinations[@]}]=$candidate
  fi
fi

for skills_parent in "${destinations[@]}"; do
  [[ "$skills_parent" != / ]] || die 'The filesystem root cannot be a skills parent directory.'
  destination="$skills_parent/$SKILL_NAME"
  assert_plain_path "$destination"
  case "$destination/" in "$PACKAGE_DIR/"*) die 'The installation destination must be outside this release package.' ;; esac
  case "$PACKAGE_DIR/" in "$destination/"*) die 'The installation destination must not contain this release package.' ;; esac
  if [[ -d "$destination" ]]; then
    [[ -z "$(find "$destination" -type l -print -quit)" ]] || die "Existing installation contains a symlink: $destination"
    [[ -z "$(find "$destination" ! -type f ! -type d -print -quit)" ]] || die "Existing installation contains a non-regular file: $destination"
  fi
  assert_plain_path "${skills_parent%/*}/skill-backups/$SKILL_NAME"
  printf 'Destination: %s\n' "$destination"
done

if [[ ${#destinations[@]} -eq 2 ]]; then
  first_destination="${destinations[0]}/$SKILL_NAME/"
  second_destination="${destinations[1]}/$SKILL_NAME/"
  case "$first_destination" in "$second_destination"*) die 'The two installation destinations must not be nested inside one another.' ;; esac
  case "$second_destination" in "$first_destination"*) die 'The two installation destinations must not be nested inside one another.' ;; esac
fi

if [[ $dry_run -eq 1 ]]; then
  printf 'Dry run complete. No installation files or directories were changed.\n'
  exit 0
fi

for skills_parent in "${destinations[@]}"; do
  destination="$skills_parent/$SKILL_NAME"
  if [[ -d "$destination" ]] && diff -qr -- "$PAYLOAD_DIR" "$destination" >/dev/null 2>&1; then
    printf 'Already up to date: %s\n' "$destination"
    continue
  fi
  assert_plain_path "$destination"
  mkdir -p -- "$skills_parent"
  staging_parent=${skills_parent%/*}
  active_stage=$(mktemp -d "$staging_parent/.warren-buffett-stage.XXXXXX")
  cp -pR -- "$PAYLOAD_DIR/." "$active_stage/"
  active_destination=$destination
  active_backup=
  if [[ -d "$destination" ]]; then
    backup_parent="$staging_parent/skill-backups/$SKILL_NAME"
    assert_plain_path "$backup_parent"
    mkdir -p -- "$backup_parent"
    stamp=$(date -u '+%Y%m%dT%H%M%SZ')
    backup="$backup_parent/$stamp-${active_stage##*.}"
    [[ ! -e "$backup" && ! -L "$backup" ]] || die "Backup path already exists: $backup"
    mv -- "$destination" "$backup"
    active_backup=$backup
    printf 'Previous version backed up: %s\n' "$backup"
  fi
  mv -- "$active_stage" "$destination"
  active_stage=
  active_backup=
  active_destination=
  printf 'Installed: %s\n' "$destination"
done
printf '\nReady. Start a new session if the skill does not appear.\n'
printf 'Codex: $warren-buffett\nClaude Code: /warren-buffett\n'

