# 0001: Run Forgejo on the Checkermint server with its own network

- Status: accepted
- Date: 2026-11-29

## Context

The club wants a Git server for children and coaches. Checkermint already
runs on an UpCloud server (2 cores, 2 GB RAM, 2 GB swap, 30 GB disk) with
Caddy as reverse proxy on ports 80 and 443. A check of the server on
2026-11-29 showed about 1 GB of available memory, 21 GB free disk and a
load average around 0.1. Forgejo needs about 120 MB idle and up to 350 MB
under load. Checkermint must keep working whatever Forgejo does.

## Decision

- Forgejo runs on the same server as a **separate Docker Compose project**
  (`checkermint-git`, checkout `/srv/checkermint-git`), not as a service of
  Checkermint's Compose file.
- **No published ports.** The Checkermint Caddy is the only entry point; it
  gets a site block for `git.checkermint.ch` (variable `GIT_ADDRESS` in
  Checkermint's `.env`) with HSTS, `X-Robots-Tag`, a CSP, `robots.txt` and
  its own request body limit.
- An **external Docker network `forgejo-proxy`** (subnet `172.30.0.0/24`),
  created once with
  `docker network create --driver bridge --subnet 172.30.0.0/24 forgejo-proxy`,
  connects only the Checkermint Caddy and Forgejo. Forgejo is not in
  `checkermint_default`, so it cannot reach Checkermint's database or app.
  Forgejo trusts proxy headers only from this subnet.
- **Checkermint has priority:** Forgejo has a hard memory limit of 512 MB
  without swap (`mem_limit`, `memswap_limit`) and `GOMEMLIMIT=400MiB`, so the
  Go runtime collects garbage well before the limit. Checkermint's
  containers get no limit.
- Checkermint starts normally when Forgejo is stopped: Caddy resolves
  `forgejo:3000` only per request, so only `git.checkermint.ch` answers
  `502` then. The network must exist, though (it is part of the server
  setup, docs/operations.md).

## Consequences

- One server, one Caddy, one set of certificates managed by Caddy;
  no second reverse proxy, no extra ports in the firewall.
- Changes to the Caddy block are Checkermint PRs (they need the maintainer's
  OK there); a Caddy restart briefly interrupts Checkermint.
- Forgejo's data is part of the UpCloud disk backup; a consistent copy comes
  from `scripts/backup.sh` at 01:30, before Checkermint's backup (02:00)
  and the UpCloud backup (02:15).
- If Forgejo grows beyond the limits, it moves to its own server; the
  Compose project and backups are already separate.
