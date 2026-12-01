#!/usr/bin/env bash
# Copy a file into a 24-hour backup, then delete the original.
# Helix: A-backspace = [":sh ~/scripts/helix-del-backup.sh \"%{buffer_name}\"", ":buffer-close"]
# Usage: helix-del-backup.sh <file>

set -euo pipefail

if [[ $# -ne 1 || -z "$1" ]]; then
  echo "Usage: helix-del-backup.sh <file>" >&2
  exit 1
fi

file=$1
backup_root="${HELIX_DEL_BACKUP_DIR:-${XDG_CACHE_HOME:-$HOME/.cache}/helix-del-backup}"
keep_minutes=1440

if [[ -L "$file" ]]; then
  kind=link
elif [[ -f "$file" ]]; then
  kind=file
elif [[ ! -e "$file" ]]; then
  echo "No such file: $file" >&2
  exit 1
else
  echo "Refusing to delete a non-file: $file" >&2
  exit 1
fi

abs=$(cd "$(dirname "$file")" && pwd -P)/$(basename "$file")
rel=${abs#/}
stamp=$(date +%Y%m%dT%H%M%S)
dest="$backup_root/$stamp/$rel"

if [[ -e "$dest" || -L "$dest" ]]; then
  dest="$dest.$$"
fi

mkdir -p "$(dirname "$dest")"

if [[ "$kind" == link ]]; then
  cp -P -- "$file" "$dest"
else
  cp -p -- "$file" "$dest"
fi

rm -f -- "$file"

if [[ -d "$backup_root" ]]; then
  find "$backup_root" -mindepth 1 -maxdepth 1 -type d -mmin +"$keep_minutes" -exec rm -rf {} +
fi

printf 'Backed up %s\n' "$dest" >&2
