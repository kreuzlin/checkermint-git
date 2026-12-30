# Operations

How Forgejo is installed, updated, backed up, restored, and how accounts are
created. Server: `ssh deploy@85.9.202.23`, checkout `/srv/checkermint-git`
(Compose project `checkermint-git`). Commands that change something on the
server need the maintainer's OK (CLAUDE.md "Server").

## 1. Installation

Done on 2026-11-29 (docs/STATUS.md). For a new server, in this order:

1. Checkermint is installed and its Caddy runs (`/srv/checkermint`).
2. Shared network, once (ADR 0001):

   ```bash
   docker network create --driver bridge --subnet 172.30.0.0/24 forgejo-proxy
   ```

   Checkermint's `compose.prod.yaml` attaches its `caddy` service to it;
   without the network Checkermint's Caddy does not start.
3. Checkout and secrets:

   ```bash
   sudo install -d -o deploy -g deploy -m 755 /srv/checkermint-git
   git clone https://github.com/kreuzlin/checkermint-git.git /srv/checkermint-git
   cd /srv/checkermint-git
   scripts/create-env.sh      # writes .env (mode 600), prints no secret
   ```

4. Start and check:

   ```bash
   docker compose up -d
   docker compose ps          # STATUS "(healthy)" after about 15 seconds
   ```

5. DNS: A and AAAA record `git` → the server (done by the maintainer at
   Hostpoint). Check with `dig +short git.checkermint.ch A` and `AAAA`.
6. Caddy: in Checkermint's `.env` set `GIT_ADDRESS=git.checkermint.ch`, then
   deploy Checkermint (its `scripts/deploy.sh`); Caddy gets the certificate.
7. Backups: cron of `deploy` (section 3).
8. Admin account and organisation (section 5).

## 2. Updates

Dependabot opens a PR when a new patch or minor version of the pinned LTS
line is published (`.github/dependabot.yml`, weekly on Monday, 3 days after
the release; security updates at once). Major versions are ignored; the
next LTS is a planned upgrade.

**Small updates** – a new patch version within the current minor (e.g.
15.0.12 to 15.0.15), opened by Dependabot and changed by no one else, only
the `image:` line, all checks green and not older than 24 hours (the full
rule: CLAUDE.md, "Merging") – are merged and installed without asking, by
the maintainer's automatic update job or by Claude:

1. Merge the PR (squash).
2. On the server, with a 15-day backup retention for this run (so the
   backup made by the update does not remove one the nightly run keeps):

   ```bash
   cd /srv/checkermint-git && KEEP_DAYS=15 scripts/update.sh
   ```

   It pulls `main`, makes a backup, pulls the image, recreates the container
   and waits up to 5 minutes for `healthy`. The last line must be
   `Forgejo is healthy: <image>`.
3. Check: the container runs the new image and is healthy,
   https://git.checkermint.ch shows the sign-in page ("VRoboT Git"), and
   `docker compose logs --since <start of the update> forgejo` has no `[E]`
   line.
4. If a check fails: **rollback** (below) with the backup `update.sh` just
   made and the image it printed as "Running now". The same version is not
   installed again until the cause is known.

Other updates (a new minor version, red checks, any other change): read the
release notes (https://codeberg.org/forgejo/forgejo/releases), ask the
maintainer for the OK (CLAUDE.md), then the same steps and record the
version in `docs/STATUS.md`.

The same script applies changed settings in `compose.yaml`.

### Rollback

Forgejo migrates its database when a new version starts. Its documentation
does not promise that an older version runs on a database a newer one has
opened; its way back is the backup made before the update. A rollback is
therefore always **previous image + the backup from before the update**
(`scripts/update.sh` prints the previous image and makes the backup first):

```bash
cd /srv/checkermint-git
scripts/rollback.sh backups/forgejo-<made by update.sh>.tar.gz <previous image>
```

It stops Forgejo, copies the data volume into a new volume
`checkermint-git_forgejo_data_failed-<time>` (kept: nothing of the failed
state is lost), restores the backup into the data volume, sets the previous
image in `compose.yaml` and waits for `healthy`. Tested on 2026-12-30 on a
throwaway copy (own Compose project on an internal network, restored from
the nightly backup): 15.0.12, backup, update to 15.0.15 – which did not
start (see `docs/STATUS.md`) – then `scripts/rollback.sh`: 15.0.12 healthy
again after 8 seconds, users and every branch equal to before the update.

Afterwards `compose.yaml` on the server differs from `main` on purpose. Once
the cause is known: open a revert PR for the update on GitHub (or a fix),
merge it, `git checkout -- compose.yaml && git pull --ff-only`, so the
server matches `main` again, and remove the kept volume when it is no longer
needed. Changes made in Forgejo after the backup are only in the kept
volume.

## 3. Backups

- `scripts/backup.sh` runs nightly at **01:30** by cron of `deploy`:

  ```cron
  30 1 * * * cd /srv/checkermint-git && scripts/backup.sh
  ```

  It runs before Checkermint's backup (02:00) and the UpCloud disk backup
  (02:15), so the UpCloud backup contains a fresh Forgejo backup.
- Content: `forgejo dump` as `backups/forgejo-YYYY-MM-DD-HHMMSS.tar.gz`
  (mode 600): repositories, the database as SQL (`forgejo-db.sql`) and as a
  file copy, `app.ini` **including the secrets**, avatars and attachments.
  Logs, search indexes and cached archives are left out.
- Kept **14 days** (`KEEP_DAYS`); older files are deleted by the script.
- Off the server: only through the UpCloud backups of the whole disk
  (same provider, retention set in the UpCloud control panel). There is no
  copy outside UpCloud.

## 4. Restore

### Restore test

Changes nothing on the live Forgejo:

```bash
cd /srv/checkermint-git && scripts/test-restore.sh   # newest backup
```

It restores the backup into a throwaway volume, starts a throwaway Forgejo
container (no network, no ports), waits for its healthcheck and compares
users and every branch and tag of every repository with the live
instance. Container and volume are removed afterwards (`docker rm -f -v`,
`docker volume rm`), also after an error, Ctrl-C or a lost connection;
leftovers of a run that was killed are removed at the next start. The last line must be
`Restore matches the live Forgejo: yes`. Run it after changes to the backup
scripts, after updates and a few times a year. Results: docs/STATUS.md.

### Restore for real

Replaces the live data with a backup (stop and think first; make a fresh
`scripts/backup.sh` of the current state if it is worth keeping):

```bash
cd /srv/checkermint-git
docker compose down
docker volume rm checkermint-git_forgejo_data
scripts/restore.sh backups/forgejo-YYYY-MM-DD-HHMMSS.tar.gz checkermint-git_forgejo_data
docker compose up -d && docker compose ps
```

`restore.sh` builds a fresh SQLite database from `forgejo-db.sql` (with
python3 on the server; it adds `unistr()` for SQLite versions before 3.50)
and refuses volumes that are not empty. The restored `app.ini` carries the
secrets of the backup; `.env` must hold the same values (it does, unless it
was recreated).

From an UpCloud backup: attach the backup as an extra disk, copy
`/srv/checkermint-git/backups/` from it and restore as above.

## 5. Accounts

### Email addresses

Forgejo needs an email address per account, but sends no mail
(ADR 0002). Every account gets **`<username>@noreply.invalid`**:

- `.invalid` is reserved (RFC 2606, RFC 6761) and never resolves, so a mail
  to it can never be delivered, whatever DNS records exist;
- it is not a name under checkermint.ch, where a wildcard record or a later
  record could make a name resolve and receive mail;
- no real addresses of children or coaches are stored.

### Admin account

Created once by the maintainer, so that the one-time password appears only
in the maintainer's terminal:

```bash
ssh -t deploy@85.9.202.23 'cd /srv/checkermint-git && docker compose exec forgejo forgejo admin user create --admin --username linard --email linard@noreply.invalid --random-password --must-change-password'
```

Sign in at https://git.checkermint.ch with the printed password and set a
new one. An API token of an account that still has to change its password
is refused, so the next step comes after the first sign-in.

### API token for the scripts

`scripts/setup-org.sh` and `scripts/create-participant.sh` need an admin
token. Create it in Forgejo: avatar → **Einstellungen** → **Anwendungen**,
section **Neuer Zugangstoken**: a name, permissions `admin`, `organization`
and `repository` with read and write. Paste it at the hidden prompt of the
script (or `export FORGEJO_TOKEN=…` in the same shell). Delete the token
afterwards on the same page (**Löschen**).

### Organisation (once)

```bash
cd /srv/checkermint-git && scripts/setup-org.sh     # COACH=linard by default
```

Creates the organisation **VRoboT** (private), the team **Coaches** (admin
on all repositories of the organisation), the team **Teilnehmende** (only
read access to `beispiele`), the private repository **beispiele** with the
files of `examples/beispiele/`, and adds `linard` to Coaches. Further
coaches: create an account (as for a participant, but without the script),
then Organisation → Teams → Coaches → add member.

### Accounts for participants

Per child, with the Checkermint nickname in lower case:

```bash
cd /srv/checkermint-git && scripts/create-participant.sh <nickname>
```

- account `<nickname>` with `<nickname>@noreply.invalid`, no real name,
  private profile, one-time password that must be changed at the first
  sign-in (printed once by the script – hand it over on paper);
- private repository `VRoboT/<nickname>` with a German README; the child
  writes (collaborator), the Coaches read and write (their team has every
  repository), other children do not see it;
- member of Teilnehmende, so the child reads `beispiele`.

The child signs in at https://git.checkermint.ch, sets a password of at
least 8 characters and finds both repositories on the start page.

### Forgotten password

Forgejo sends no mail. A new one-time password that must be changed at the
next sign-in (the admin form in Forgejo 15 cannot set "must change"):

```bash
cd /srv/checkermint-git
pw=$(LC_ALL=C tr -dc 'abcdefghjkmnpqrstuvwxyz23456789' < /dev/urandom | head -c 10)
docker compose exec forgejo forgejo admin user change-password --username <nickname> --password "$pw" --must-change-password
echo "$pw"   # hand it over on paper
```

Without the server: avatar → **Administration** → **Benutzerkonten** → edit
the account → **Passwort** → **Benutzerkonto aktualisieren**; the child then
sets an own password under Einstellungen → Konto.

### Removing an account

Administration → Benutzerkonten → edit the account → **Benutzerkonto
löschen** (delete the repository `VRoboT/<nickname>` first, or transfer it).
Needs the maintainer's OK (CLAUDE.md).
