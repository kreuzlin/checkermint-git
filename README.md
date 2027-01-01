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
| `examples/beispiele/` | Initial content of the repository `VRoboT/beispiele` |
| `docs/STATUS.md` | Current state, open points, next steps |
| `docs/operations.md` | Accounts; where the operation of the server is described |
| `docs/decisions/` | Architecture decision records |
| `CLAUDE.md` | Working rules |

What runs Forgejo (Compose file with all settings, backup, restore, update) is in
[`server/git/`](https://github.com/kreuzlin/checkermint/tree/main/server/git) of
`kreuzlin/checkermint`, because one deploy installs the whole server (ADR 0005).
