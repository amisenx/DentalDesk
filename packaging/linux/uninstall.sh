#!/bin/bash
# Removes the installed DentalDesk package.
# Clinic records stay in each user's home directory.
set -euo pipefail

if [[ "$(id -u)" -ne 0 ]]; then
  if ! command -v sudo >/dev/null 2>&1; then
    echo "Run this uninstaller as root." >&2
    exit 1
  fi
  exec sudo -- "$0" "$@"
fi

status="$(dpkg-query -W -f='${Status}' dentaldesk 2>/dev/null || true)"
if [[ "$status" != "install ok installed" ]]; then
  echo "DentalDesk is not installed."
  exit 0
fi

echo "Removing DentalDesk. Clinic records stay in each user's home directory."
exec apt-get remove -y dentaldesk
