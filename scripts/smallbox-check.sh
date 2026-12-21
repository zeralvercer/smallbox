#!/bin/sh
# smallbox-check.sh — one-shot health report for a tiny Linux server.
# Read-only. Exits 1 if anything needs attention, 0 otherwise.
# POSIX sh, no dependencies beyond coreutils/procps.

status=0
warn() { printf 'WARN  %s\n' "$1"; status=1; }
ok()   { printf 'ok    %s\n' "$1"; }

# --- memory -------------------------------------------------------------
mem_total=$(awk '/^MemTotal:/{print $2}' /proc/meminfo)
mem_avail=$(awk '/^MemAvailable:/{print $2}' /proc/meminfo)
swap_total=$(awk '/^SwapTotal:/{print $2}' /proc/meminfo)
swap_free=$(awk '/^SwapFree:/{print $2}' /proc/meminfo)
if [ -n "$mem_total" ] && [ "$mem_total" -gt 0 ]; then
  pct=$(( mem_avail * 100 / mem_total ))
  if [ "$pct" -lt 15 ]; then
    warn "memory: only ${pct}% available ($((mem_avail/1024)) MiB of $((mem_total/1024)) MiB)"
  else
    ok "memory: ${pct}% available ($((mem_avail/1024)) MiB of $((mem_total/1024)) MiB)"
  fi
fi
if [ -n "$swap_total" ] && [ "$swap_total" -gt 0 ]; then
  swap_used=$(( swap_total - swap_free ))
  pct=$(( swap_used * 100 / swap_total ))
  if [ "$pct" -gt 50 ]; then
    warn "swap: ${pct}% used — the box is living on swap, cut a service"
  else
    ok "swap: ${pct}% used"
  fi
else
  warn "swap: none configured — on a small box, swap is the safety net"
fi

# --- disk ---------------------------------------------------------------
seen_fs=" "
for mount in / /var /srv; do
  [ -d "$mount" ] || continue
  line=$(df -P "$mount" 2>/dev/null | tail -n 1)
  [ -n "$line" ] || continue
  fs=$(printf '%s' "$line" | awk '{print $1}')
  case "$seen_fs" in *" $fs "*) continue ;; esac
  seen_fs="$seen_fs$fs "
  used_pct=$(printf '%s' "$line" | awk '{gsub(/%/,"",$5); print $5}')
  avail=$(printf '%s' "$line" | awk '{print $4}')
  if [ "$used_pct" -ge 85 ]; then
    warn "disk $mount: ${used_pct}% used, $((avail/1024)) MiB free"
  else
    ok "disk $mount: ${used_pct}% used, $((avail/1024)) MiB free"
  fi
done

# --- failed systemd units ------------------------------------------------
if command -v systemctl >/dev/null 2>&1; then
  failed=$(systemctl --failed --no-legend --plain 2>/dev/null | wc -l)
  if [ "$failed" -gt 0 ]; then
    warn "systemd: $failed failed unit(s) — systemctl --failed"
  else
    ok "systemd: no failed units"
  fi
fi

# --- pending security updates (Debian/Ubuntu) ----------------------------
if [ -r /var/lib/update-notifier/updates-available ]; then
  sec=$(grep -c 'security' /var/lib/update-notifier/updates-available 2>/dev/null)
  sec=${sec:-0}
  if [ "$sec" -gt 0 ]; then
    warn "updates: security updates pending"
  else
    ok "updates: no security updates pending"
  fi
fi

# --- listening ports ------------------------------------------------------
if command -v ss >/dev/null 2>&1; then
  ports=$(ss -tlnH 2>/dev/null | awk '{print $4}' | sed 's/.*://' | sort -un | tr '\n' ' ')
  ok "listening TCP ports: ${ports:-none}"
fi

# --- load -----------------------------------------------------------------
load=$(awk '{print $1}' /proc/loadavg)
cpus=$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 1)
ok "load (1m): $load on $cpus cpu(s)"

exit "$status"
