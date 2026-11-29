# checkermint-git

[Forgejo](https://forgejo.org) for the VRoboT robotics club at
**https://git.checkermint.ch** – the club's workshop for code: children and
coaches download examples, keep their own programs and save versions. Tasks,
submissions and reviews stay in
[Checkermint](https://github.com/kreuzlin/checkermint) (ADR 0003).

Forgejo runs on the Checkermint server as its own Docker Compose project
behind the Checkermint Caddy (ADR 0001). Nothing is visible without an
account, there is no registration, Git works over HTTPS only.

## Contents

| Path | What |
|---|---|
| `compose.yaml` | Forgejo service with all settings (`FORGEJO__…` variables) |
| `.env.example` | Placeholders for the two secrets (`scripts/create-env.sh`) |
| `scripts/` | Create `.env`, backup, restore, restore test, update, organisation setup, participant accounts |
| `examples/beispiele/` | Initial content of the repository `VRoboT/beispiele` |
| `docs/STATUS.md` | Current state, open points, next steps |
| `docs/operations.md` | Installation, update, backup, restore, accounts |
| `docs/decisions/` | Architecture decision records |
| `CLAUDE.md` | Working rules |

## Quick reference (on the server, in `/srv/checkermint-git`)

```bash
docker compose ps                       # state and health
docker compose logs --tail 50 forgejo   # logs
scripts/backup.sh                       # backup now (also nightly at 01:30)
scripts/test-restore.sh                 # restore test with a throwaway container
scripts/update.sh                       # apply the version on main (after an approved update PR)
```

Details: [`docs/operations.md`](docs/operations.md).
