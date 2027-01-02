# 0002: Base settings of Forgejo

- Status: accepted
- Date: 2026-11-29

## Context

The users are children aged 7 to 16 and their coaches. The privacy
principles of Checkermint apply: nothing public, nothing indexed, no
third-party requests, as little personal data as possible. The server is
small, and the club has no one to run extra services.

## Decision

All settings are environment variables (`FORGEJO__<section>__<KEY>`) in
`compose.yaml`, versioned in this repository; only `SECRET_KEY` and
`INTERNAL_TOKEN` come from `.env`.

- **SQLite** as database: no second database server, one volume holds
  everything, backups with `forgejo dump`. Enough for a club with a few
  dozen users.
- **No SSH**: `DISABLE_SSH=true`, `START_SSH_SERVER=false`. Git works over
  HTTPS only, through the existing ports 80 and 443. Port 22 stays the
  server's administration port.
- **No mail**: `[mailer] ENABLED=false`; accounts and password resets are done
  by coaches. Email addresses are placeholders that are never delivered
  (`<username>@noreply.invalid`, docs/operations.md).
- **Sign-in required for everything**: no registration
  (`DISABLE_REGISTRATION`), `REQUIRE_SIGNIN_VIEW` for all pages and the API,
  explore pages need sign-in and hide users, organisations and code search;
  landing page is the login.
- **Private by default**: new repositories private, users and organisations
  private; regular users cannot create repositories
  (`MAX_CREATION_LIMIT=0`) or organisations; admins create the repositories
  in the organisation.
- **Switched off**: Actions, packages, federation, LFS, badges (they load
  images from shields.io), OpenID sign-in, OAuth2 provider, the update
  checker (it queries a third-party DNS name), Swagger UI.
- **No third-party requests**: `OFFLINE_MODE` (no CDN, no Gravatar),
  `DISABLE_GRAVATAR`, no federated avatars, and a Content Security Policy in
  the Caddy block (only `self`, `data:` and `blob:`), so even an external
  image in a README is not loaded.
- **German interface for everyone** (`[i18n] LANGS=de-DE,en-US`). Until 2027-01-02 only
  `de-DE`, because with a second language browsers set to English show English. But
  Forgejo takes its English texts from there too and does not start when one without a
  translation is missing (#23). So English is the second language, and the Checkermint
  Caddy sends `Accept-Language: de-DE` for every browser. Who picks English in the
  language menu gets English.
- **Not indexed**: `robots.txt` (`Disallow: /`) and `X-Robots-Tag: noindex,
  nofollow` come from the Caddy block. A `robots.txt` in Forgejo's custom
  folder would need a bind mount into the data volume, which makes the
  folder root-owned and stops the rootless container from starting.
- **Upload limits**: 10 MB per file and 20 files per upload in the browser
  (`[repository.upload]`), 10 MB and 5 files for attachments. Forgejo checks
  these sizes in the browser; the hard limit on the server is the Caddy
  `request_body` of 100 MB per request, which also caps a single `git push`.
  Robot programs are a few kilobytes.
- **Trusted proxy** only from the `forgejo-proxy` subnet (the v15 image
  default is `*`); reverse proxy authentication stays off.

## Consequences

- Children cannot sign up, browse other users or create repositories; the
  coaches' scripts create accounts and repositories (docs/operations.md).
- Members of the organisation see the nicknames of the other members (Forgejo
  shows all members to members); profiles and repositories of others stay
  hidden.
- Pushes larger than 100 MB fail with `413`; large files do not belong here.
- Changing a setting is a PR to `compose.yaml` and a restart
  (`scripts/update.sh`), after the maintainer's OK.
