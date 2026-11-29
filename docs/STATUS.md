# Project status

Current state of the club's Forgejo and the next steps. **Every PR updates
this file** (at least "Last updated" and whatever the PR changes). Details
live in the linked docs; open work lives in GitHub issues.

_Last updated: 2026-11-29 (PR "Add the working rules and the operations documentation")_

## Live

- Forgejo **15.0.12 LTS** (rootless image, pinned by digest) runs on the
  Checkermint server since 2026-11-29, Compose project `checkermint-git`,
  checkout `/srv/checkermint-git`. Healthy, about 97 MiB of the 512 MiB
  limit when idle.
- **Not reachable from outside yet**: no published port; waiting for the DNS
  record `git` (maintainer) and the Caddy block in Checkermint
  (kreuzlin/checkermint#161).
- No accounts, no organisation yet (section "Next steps").

## Infrastructure

| What | Where |
|---|---|
| Server | Checkermint server (UpCloud, Ubuntu 26.04), `ssh deploy@85.9.202.23`; see Checkermint's `docs/STATUS.md` |
| Checkout | `/srv/checkermint-git` (owner `deploy`), `.env` with `FORGEJO_SECRET_KEY` and `FORGEJO_INTERNAL_TOKEN` (mode 600, created by `scripts/create-env.sh` on 2026-11-29) |
| Container | `checkermint-git-forgejo-1`, `mem_limit`/`memswap_limit` 512 MB, `GOMEMLIMIT=400MiB`, healthcheck `/api/healthz`, no ports |
| Data | volume `checkermint-git_forgejo_data` (`/var/lib/gitea`: repositories, SQLite, `app.ini`) |
| Network | `forgejo-proxy` (`172.30.0.0/24`), created 2026-11-29 with `docker network create --driver bridge --subnet 172.30.0.0/24 forgejo-proxy`; shared only with the Checkermint Caddy (ADR 0001) |
| Address | https://git.checkermint.ch through the Checkermint Caddy (block `{$GIT_ADDRESS}`) – pending |
| Backups | cron of `deploy` `30 1 * * * cd /srv/checkermint-git && scripts/backup.sh` (since 2026-11-29), `backups/`, 14 days; then Checkermint 02:00, UpCloud 02:15 |
| Restore test | 2026-11-29 on the server: "Restore matches the live Forgejo: yes" (empty instance: 0 users, 0 repositories) |
| Updates | Dependabot (`docker-compose`, weekly; GitHub Actions monthly); update PRs need the maintainer's OK; `scripts/update.sh` |
| GitHub | public repository, squash merge only (PR title/body), auto-merge, head branches deleted; ruleset "protect main" (PR, checks "Compose config" and "Shellcheck", up to date with `main`, no force push/deletion, no bypass) |

Runbook: [`operations.md`](operations.md). Decisions:
[`decisions/`](decisions/) (0001 server and network, 0002 base settings,
0003 workshop and submission, 0004 image).

## Done

- #1 Forgejo configuration (`compose.yaml`, `.env.example`,
  `scripts/create-env.sh`).
- #3 backups, restore test, update path, Dependabot; #9 backup of an
  instance without repositories; #11 restore with the server's SQLite 3.46
  (`unistr()`).
- #4 organisation setup (`scripts/setup-org.sh`), participant script
  (`scripts/create-participant.sh`, prepared, not run), examples for
  `VRoboT/beispiele`.
- #2 working rules (`CLAUDE.md`, `/start`), README, this file,
  `operations.md`, ADRs 0001–0004.

## Open

- DNS `git` (A and AAAA) at Hostpoint – maintainer.
- Caddy block and `GIT_ADDRESS` in Checkermint (kreuzlin/checkermint#161).
- Admin account `linard` (created by the maintainer, docs/operations.md
  section 5), then `scripts/setup-org.sh` with a temporary token.
- Dependabot ignored the major-version rule (it names the image
  `forgejo/forgejo`) and proposed 17.0.2 in PR #8 – fix the rule, close #8.
- `hallo_ev3.py` is not yet tested on a brick.
- Forgejo 15 LTS reaches its end of life on 2027-07-15: plan the upgrade to
  the next LTS (19.0, planned for April 2027).

## Next steps

1. DNS, Caddy block, certificate; check from outside.
2. Admin account, organisation, teams, `beispiele`; restore test again with
   data.
3. Accounts for the children with `scripts/create-participant.sh` (separate
   OK from the maintainer).
