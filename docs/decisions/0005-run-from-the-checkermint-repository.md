# 0005: What runs Forgejo is in the repository of Checkermint

- Status: accepted (maintainer, 2027-01-01)
- Date: 2027-01-01
- After kreuzlin/checkermint, ADR 0025

## Context

Forgejo shares the server and Caddy with Checkermint (ADR 0001). Until now this
repository held its Compose file and scripts, and a checkout on the server applied them
by hand. The maintainer decided that everything that controls that server comes to it
only through a deploy he approves, and that Claude Code works there without rights.

## Decision

- The Compose file with all settings, the image, the backup, restore and update scripts
  and the scripts for accounts are in `server/git/` of `kreuzlin/checkermint`. One deploy
  of the machine installs them together with the rest of the server. Two repositories
  for one server would mean two deploys that can contradict each other.
- This repository keeps what belongs to the club's Git server as such: why it is set up
  this way (`docs/decisions/`), how it is used and how accounts are handled
  (`docs/operations.md`), and the content of `VRoboT/beispiele`.
- Accounts are made by the maintainer only. The scripts for them need an admin token and
  print a password, so Claude Code has no command for them.
- `scripts/setup-org.sh` did its work once, on 2026-11-29, and is not kept. It is in the
  history of this repository (commit `b4578ab`).

## Consequences

- Dependabot proposes a new Forgejo image in `kreuzlin/checkermint`. It is live only after
  a deploy of the machine, which makes a backup right before and goes back with it if the
  new version does not work.
- ADRs 0001 to 0004 stay valid; where they name `compose.yaml` and `scripts/`, the files
  are now in `server/git/` there.
