#!/usr/bin/env bash
# Double-click in Finder, or run this file from a terminal.
set -u
buffett_package_dir="$(cd -P -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
bash "$buffett_package_dir/install.sh" "$@"
buffett_exit=$?
if [[ -t 0 ]]; then
  printf '\nPress Return to close this window...'
  read -r buffett_unused || true
fi
exit "$buffett_exit"

