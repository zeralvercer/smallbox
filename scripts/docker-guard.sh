#!/bin/sh
# docker-guard.sh — audit running containers on a small server.
# Flags containers with no memory limit and log files growing unbounded.
# Read-only. Exits 1 if anything is flagged.

status=0
warn() { printf 'WARN  %s\n' "$1"; status=1; }
ok()   { printf 'ok    %s\n' "$1"; }

if ! command -v docker >/dev/null 2>&1; then
  echo "docker not found — nothing to audit"
  exit 0
fi

if ! containers=$(docker ps -q 2>/dev/null); then
  warn "docker daemon unreachable — containers not audited"
  exit 1
fi
if [ -z "$containers" ]; then
  ok "no running containers"
  exit 0
fi

for id in $containers; do
  name=$(docker inspect -f '{{.Name}}' "$id" | sed 's|^/||')
  mem=$(docker inspect -f '{{.HostConfig.Memory}}' "$id")
  if [ "$mem" = "0" ] || [ -z "$mem" ]; then
    warn "$name: no memory limit — one leak can take the whole box down"
  else
    ok "$name: memory limit $((mem/1024/1024)) MiB"
  fi

  log=$(docker inspect -f '{{.LogPath}}' "$id")
  if [ -n "$log" ] && [ -f "$log" ]; then
    size_mb=$(( $(wc -c < "$log") / 1024 / 1024 ))
    if [ "$size_mb" -ge 100 ]; then
      warn "$name: log file is ${size_mb} MiB — set log-opts max-size/max-file"
    else
      ok "$name: log file ${size_mb} MiB"
    fi
  fi

  restart=$(docker inspect -f '{{.HostConfig.RestartPolicy.Name}}' "$id")
  if [ "$restart" = "no" ] || [ -z "$restart" ]; then
    warn "$name: restart policy is '$restart' — it will not come back after a reboot"
  fi
done

# daemon-level log rotation
if [ -r /etc/docker/daemon.json ] && grep -q 'max-size' /etc/docker/daemon.json; then
  ok "daemon.json: log rotation configured"
else
  warn "daemon.json: no log rotation — on a 5 GB disk this is how servers die"
fi

exit "$status"
