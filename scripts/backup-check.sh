#!/bin/sh
# backup-check.sh — is the backup real?
# Checks a restic repository has a recent snapshot, then performs a
# test restore of the newest snapshot into a scratch directory.
# A backup you have never restored is a hope, not a backup.
#
# Usage: RESTIC_REPOSITORY=... RESTIC_PASSWORD_FILE=... backup-check.sh [max_age_days]

set -u
max_age_days=${1:-8}
case "$max_age_days" in
  ''|*[!0-9]*) echo "usage: backup-check.sh [max_age_days]" >&2; exit 2 ;;
esac
status=0
warn() { printf 'WARN  %s\n' "$1"; status=1; }
ok()   { printf 'ok    %s\n' "$1"; }

if ! command -v restic >/dev/null 2>&1; then
  echo "restic not found"
  exit 1
fi
if [ -z "${RESTIC_REPOSITORY:-}" ]; then
  echo "set RESTIC_REPOSITORY (and RESTIC_PASSWORD_FILE) first"
  exit 1
fi

latest=$(restic snapshots --latest 1 --json 2>/dev/null \
  | sed -n 's/.*"time":"\([^"]*\)".*/\1/p' | head -n 1)
if [ -z "$latest" ]; then
  warn "no snapshots found in $RESTIC_REPOSITORY"
  exit 1
fi
ok "latest snapshot: $latest"

# age check (GNU date; skip quietly where unavailable)
snap_epoch=$(date -d "$latest" +%s 2>/dev/null || echo "")
if [ -n "$snap_epoch" ]; then
  age_days=$(( ( $(date +%s) - snap_epoch ) / 86400 ))
  if [ "$age_days" -gt "$max_age_days" ]; then
    warn "latest snapshot is ${age_days} days old (limit ${max_age_days})"
  else
    ok "snapshot age: ${age_days} day(s)"
  fi
fi

scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT INT TERM
if restic restore latest --target "$scratch" >/dev/null 2>&1; then
  files=$(find "$scratch" -type f | wc -l)
  if [ "$files" -gt 0 ]; then
    ok "test restore: $files file(s) restored cleanly"
  else
    warn "test restore: completed but restored no files"
  fi
else
  warn "test restore FAILED — the backup cannot be trusted"
fi

exit "$status"
