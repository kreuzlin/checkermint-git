# 0004: Forgejo LTS, rootless image from Codeberg, pinned by digest

- Status: accepted
- Date: 2026-11-29

## Context

Forgejo publishes a stable release every quarter; once a year a release is
an LTS with about 15 months of support. On 2026-11-29 the LTS is **15.0**
(released 2026-04-16, end of life 2027-07-15), the newest stable is 17.0
(end of life 2027-01-28). The next LTS, 19.0, is planned for April 2027.

The official images are published at `codeberg.org/forgejo/forgejo` (mirror
`data.forgejo.org`) in two variants: the regular image (starts as root,
runs OpenSSH and Forgejo under s6) and the rootless image (runs as user
1000, only Forgejo with its built-in SSH server).

## Decision

- **LTS line 15**, currently `15.0.12`. Major upgrades (to the next LTS) are
  planned steps with their own PR, not automatic updates.
- **Rootless variant** (`15.0.12-rootless`):
  - no root process in the container, smaller attack surface;
  - no OpenSSH: we need no SSH at all (ADR 0002), and the built-in SSH server
    is switched off;
  - one volume (`/var/lib/gitea`) holds data, repositories and `app.ini`;
  - the files belong to user 1000, which is `deploy` on the server, so
    backups and restores need no `sudo`.
- **Pinned to tag and digest** in `compose.yaml`
  (`…:15.0.12-rootless@sha256:…`): the server runs exactly the reviewed
  image; a changed tag on the registry cannot slip in.
- Only the official registry `codeberg.org`.
- **Updates** come as Dependabot PRs (ecosystem `docker-compose`, weekly),
  limited to patch and minor versions; major versions are ignored. They are
  merged after the maintainer's OK and applied with `scripts/update.sh`
  (docs/operations.md "Updates").
- The v15 image trusts proxy headers from `*` by default; `compose.yaml`
  limits it to the shared network (ADR 0002).

## Consequences

- The next LTS (19.0) is a planned upgrade before 15.0 reaches its end of
  life on 2027-07-15 (docs/STATUS.md).
- Forgejo cannot be downgraded after a version has migrated the database;
  a rollback is a restore of the backup that `scripts/update.sh` makes
  first.
