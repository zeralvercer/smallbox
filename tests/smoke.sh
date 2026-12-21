#!/bin/sh
# Smoke tests: every script must run under POSIX sh and exit with its
# documented code (0 = ok, 1 = needs attention). Anything else is a bug.
# Warnings about the test machine itself (no swap, low memory) are fine.

set -u
cd "$(dirname "$0")/.." || exit 2
fail=0

check() {
  name=$1; shift
  out=$("$@" 2>&1); code=$?
  case "$code" in
    0|1) printf 'ok    %s (exit %s)\n' "$name" "$code" ;;
    *)   printf 'FAIL  %s (exit %s)\n%s\n' "$name" "$code" "$out"; fail=1 ;;
  esac
}

for script in scripts/*.sh; do
  if sh -n "$script"; then
    printf 'ok    syntax %s\n' "$script"
  else
    printf 'FAIL  syntax %s\n' "$script"; fail=1
  fi
done

check smallbox-check sh scripts/smallbox-check.sh
check docker-guard   sh scripts/docker-guard.sh

# Without RESTIC_REPOSITORY (or restic) backup-check must refuse, exit 1.
check backup-check-no-repo env -u RESTIC_REPOSITORY sh scripts/backup-check.sh

# A non-numeric age limit is a usage error, exit 2.
if sh scripts/backup-check.sh banana >/dev/null 2>&1; then
  code=0
else
  code=$?
fi
if [ "$code" -eq 2 ]; then
  printf 'ok    backup-check rejects non-numeric max_age_days\n'
else
  printf 'FAIL  backup-check accepted non-numeric max_age_days\n'; fail=1
fi

exit "$fail"
