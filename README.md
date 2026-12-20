# smallbox

Small, dependency-free shell tools for running a tiny Linux server
(512 MB–1 GB RAM, a few GB of disk, often IPv6-only) without it dying
quietly at 3 a.m.

Born from the notes at [Zeral's Linux Notes](https://z18.dpdns.org/):
every script here is the executable version of something a note
recommends doing by hand.

## Tools

| Script | What it does |
| --- | --- |
| `scripts/smallbox-check.sh` | One-shot health report: memory, swap, disk, failed units, pending security updates, listening ports |
| `scripts/docker-guard.sh` | Audits running containers for missing memory limits and unbounded log growth |
| `scripts/backup-check.sh` | Verifies a restic repository has a recent snapshot and that a test restore actually works |

All three are POSIX `sh`, read-only by default, and safe to run from
cron. They print plain text and exit non-zero when something needs
attention, so they compose with any alerting you already have.

## Quick start

```sh
git clone https://github.com/zeralvercer/smallbox.git
cd smallbox
sh scripts/smallbox-check.sh
```

## Why a server?

The documentation site is static today. A small always-on server would
let the project run a public demo: the check scripts against a real
512 MB box, published as a live status page, plus CI that runs the
scripts on every commit against a minimal container. That is exactly
the environment the tools are written for, and the one place their
output can be shown honestly instead of as screenshots.

## Licence

MIT — see [LICENSE](LICENSE).

Maintainer: Zeral Vercer (zeralvercer@gmail.com)
