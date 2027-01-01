# Project status

Current state of the club's Forgejo and the next steps. **Every PR updates
this file** (at least "Last updated" and whatever the PR changes). Details
live in the linked docs; open work lives in GitHub issues.

_Last updated: 2027-01-01 (PR "Move what runs Forgejo to the repository of Checkermint")_

## Live

- **What runs Forgejo is in `kreuzlin/checkermint`, `server/git/`** since 2027-01-01
  (ADR 0005): Compose file, scripts, backups, updates. Older entries below that name
  `compose.yaml`, `scripts/…`, `/srv/checkermint-git` or `deploy@` describe the setup
  before.
- **Forgejo 15.0.15 (PR #20) does not start with this configuration**
  (throwaway test 2026-12-30): it stops at once with `[F] Unable to register
  cron task rebuild_access_table Error: translation is missing for task
  "rebuild_access_table"` and restarts in a loop. Not installed (#23);
  Dependabot leaves this version out.
- Forgejo **15.0.12 LTS** (rootless image, pinned by digest) runs on the
  Checkermint server since 2026-11-29, Compose project `checkermint-git`.
  Healthy, about 126 MiB of the 512 MiB
  limit (2026-11-29, after the setup).
- **Live at https://git.checkermint.ch since 2026-11-29**: Let's Encrypt
  certificate from the Checkermint Caddy (kreuzlin/checkermint#163),
  `http` → `https`, `robots.txt` and `X-Robots-Tag` from the Caddy block.
- Accounts: admin `linard` (created by the maintainer, password changed at
  the first sign-in). Organisation **VRoboT** (private), teams **Coaches**
  (admin on all repositories; `linard`) and **Teilnehmende** (read on
  `beispiele`; no members yet), private repository **beispiele** with the
  German README and `hallo_ev3.py`. No participant accounts yet.
- Checks from outside on 2026-11-29: without sign-in `/`, `/explore/*`,
  `/VRoboT`, `/VRoboT/beispiele` and the ZIP redirect to the login,
  `/api/v1/repos/search`, `/api/v1/users/search`, `/api/v1/orgs/VRoboT` answer
  403; registration disabled; the login page loads only from
  `git.checkermint.ch`; from outside only 22, 80 and 443 are open, Forgejo
  publishes no port and runs no SSH server.

## Infrastructure

| What | Where |
|---|---|
| Server | Checkermint server (UpCloud, Ubuntu 26.04); see Checkermint's `docs/STATUS.md` |
| Container | `checkermint-git-forgejo-1`, `mem_limit`/`memswap_limit` 512 MB, `GOMEMLIMIT=400MiB`, healthcheck `/api/healthz`, no ports |
| Data | volume `checkermint-git_forgejo_data` (`/var/lib/gitea`: repositories, SQLite, `app.ini`) |
| Network | `forgejo-proxy` (`172.30.0.0/24`), created 2026-11-29 with `docker network create --driver bridge --subnet 172.30.0.0/24 forgejo-proxy`; shared only with the Checkermint Caddy (ADR 0001) |
| Address | https://git.checkermint.ch through the Checkermint Caddy (block `{$GIT_ADDRESS}`, live since 2026-11-29); DNS `git` A and AAAA → the server (maintainer, 2026-11-29) |
| Backups | nightly at 01:30, 14 days; then Checkermint 02:00, UpCloud 02:15 |
| Restore test | 2026-11-29 on the server: "Restore matches the live Forgejo: yes", first with the empty instance, then after the setup (1 user, 1 repository); throwaway container and volume removed. 2026-12-30: passed again (1 user, 1 repository, about 4 s, up to 166 MiB); a truncated backup and one with a branch missing were both reported; cleanup also after an interruption |
| Updates | Dependabot in `kreuzlin/checkermint`, live with an approved deploy of the machine |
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
- #14 Dependabot keeps to the LTS line: the ignore rule also uses the name
  `forgejo/forgejo` (PR #8 with 17.0.2 closed unmerged).
- #2 working rules (`CLAUDE.md`, `/start`), README, this file,
  `operations.md`, ADRs 0001–0004.
- #16 go-live: DNS, Caddy block, certificate, admin account,
  `scripts/setup-org.sh` (run 2026-11-29 with the temporary token
  `setup-2026-11-29`, created on the server and never shown), backup and
  restore test with data, checks from outside.

## Open

- Delete the token `setup-2026-11-29` (maintainer: avatar → Einstellungen →
  Anwendungen → Löschen).
- Participant accounts: made by the maintainer, one script per child
  (docs/operations.md, section 2).
- `hallo_ev3.py` is not yet tested on a brick.
- Forgejo 15 LTS reaches its end of life on 2027-07-15: plan the upgrade to
  the next LTS (19.0, planned for April 2027).

## Next steps

1. Maintainer deletes the setup token and tries `beispiele` (ZIP download,
   import in Pybricks Code).
2. Test `hallo_ev3.py` on a brick.
3. Accounts for the children (docs/operations.md, section 2).
