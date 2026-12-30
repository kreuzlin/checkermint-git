# CLAUDE.md

Guidelines for working on this repository (Forgejo of the VRoboT robotics
club, https://git.checkermint.ch). Applies to Claude Code and human
contributors. The rules follow those of
[Checkermint](https://github.com/kreuzlin/checkermint), whose server this
Forgejo shares.

## Session start

Every new session first works out the current state itself – the
conversation history of earlier sessions is not available. Run `/start`
(`.claude/commands/start.md`) or do the same by hand:

1. `git status --short` (uncommitted changes? ask before switching), then
   `git switch main && git pull`.
2. Read `docs/STATUS.md` – current state, open issues, next steps.
3. `git log --oneline -15`
4. `gh pr list --state open` (Dependabot update PRs that are not small
   updates wait for the maintainer's OK, see "Merging").
5. `gh issue list --state open`
6. `gh run list --limit 10`
7. Live state (read-only):
   `ssh deploy@85.9.202.23 'cd /srv/checkermint-git && git log --oneline -1 && docker compose ps'`
   and `curl -s -o /dev/null -w "%{http_code}\n" https://git.checkermint.ch/`
   (`303` to the login is correct: nothing is visible without sign-in).

Report the result to the maintainer in German before starting new work.

## Project context

- Forgejo is the club's **workshop for code**: download examples, keep the
  own code, save versions. [Checkermint](https://checkermint.ch) is the
  place for tasks, submissions and reviews; what is to be reviewed is
  uploaded there as a file (ADR 0003). Nothing in Checkermint changes for
  Forgejo.
- Runs on the Checkermint server as its own Compose project; the Checkermint
  Caddy proxies `git.checkermint.ch` to it through the Docker network
  `forgejo-proxy` (ADR 0001). Checkermint has priority.
- Users: coaches (team "Coaches") and children aged 7 to 16 (team
  "Teilnehmende"). Accounts are created by coaches only (no registration).
- Not in scope without asking: accounts shared with Checkermint, submission
  by link in Checkermint, SSH for Git, mail, Actions, packages.

## Privacy (binding)

Same principles as Checkermint:

- Nothing is visible without sign-in, nothing is indexed (`robots.txt` and
  `X-Robots-Tag` from the Caddy block, sign-in required everywhere).
- Children's accounts carry only a nickname; no real names, no real email
  addresses (`<username>@noreply.invalid`, docs/operations.md).
- No third-party requests from the browser: offline mode, no Gravatar, no
  badges, CSP in the Caddy block.
- Repositories, users and the organisation are private.

## Stack (binding)

- Forgejo LTS, rootless image from `codeberg.org/forgejo/forgejo`, pinned to
  tag and digest (ADR 0004); SQLite; settings as `FORGEJO__…` variables in
  `compose.yaml` (ADR 0002).
- Docker Compose, project name `checkermint-git`, checkout
  `/srv/checkermint-git` on the Checkermint server.
- Shell scripts (POSIX `sh`) in `scripts/`, checked by `shellcheck`.

Rationale lives in `docs/decisions/`. To deviate, write a new ADR first.

## Language

| What | Language |
|---|---|
| Conversation with the maintainer | German |
| Texts for users in Forgejo (READMEs of club repositories, descriptions) | German (Swiss spelling: «ss», never «ß») |
| Documentation (README, CLAUDE.md, docs/, ADRs) | English |
| Code: scripts, comments, commit messages | English |

## Workflow

- **One issue per PR.** Open work is tracked as GitHub issues (labels `ops`,
  `bug`, `enhancement`, `documentation`); every PR references its issue
  (`Fixes #N`).
- **Pull requests.** Never commit or push directly to `main`. Each step gets
  its own branch from an up-to-date `main`, named `<type>/<short-description>`
  (e.g. `feat/…`, `fix/…`, `docs/…`, `chore/…`). **Never stack PRs**: every
  PR starts from `main`, one after another; a PR that depends on another one
  waits until that one is merged.
- Push the branch and open a PR against `main` with `gh pr create`; the PR
  description (English) explains what changed and how it was tested. The PR
  title becomes the commit message on `main` (squash merge only).
- The ruleset "protect main" requires a PR, the CI checks "Compose config"
  and "Shellcheck", and the branch to be **up to date with `main`**; no
  force push, no deletion, no bypass. CI runs only on pull requests.
- **Merging – Claude merges every PR itself** once the checks are green:
  1. `gh pr merge <N> --squash --auto`
  2. `gh pr view <N> --json state,mergedAt,autoMergeRequest`: `MERGED`, or
     queued (wait with `gh pr checks <N> --watch`); if `main` moved
     (`mergeStateStatus` `BEHIND`), `gh pr update-branch <N>`.
  3. Apply it on the server if needed (see "Server") and report.
- **Ask first – then merge after the maintainer's OK** for every PR that
  changes:
  - the **running server** (settings in `compose.yaml` that need a restart,
    network, cron, anything with manual steps on the server),
  - the **Forgejo version** (Dependabot update PRs that are not small
    updates, see below; docs/operations.md "Updates"),
  - **secrets** (`.env`, `.env.example` variables),
  - **accounts** or **data** in Forgejo (creating, changing, deleting users,
    teams, repositories, permissions).

  Open the PR, explain in the chat what it changes and why it needs an OK,
  and wait. An OK covers only that PR. When in doubt, ask.
- **Small Forgejo updates – merged without asking** (maintainer's decision,
  2026-12-30). A Dependabot PR is a *small update* when all of these hold:
  - opened by Dependabot and changed by no one else (every commit by
    `dependabot[bot]`);
  - Forgejo only within its current minor version (e.g. 15.0.12 to
    15.0.15); actions only patch or minor versions of the same major;
  - only the files that belong to the update: the `image:` line of
    `compose.yaml`, the version of an action (`uses:`) in the workflows;
  - no change to scripts or to anything else in the workflows, no secrets;
  - all checks green, not older than 24 hours, on the current `main`.

  A small update is merged (squash) without asking – by the maintainer's
  automatic update job or by Claude. A new Forgejo image is installed with
  `scripts/update.sh` (it makes a backup right before), only when no other
  update or restore test is running. Afterwards Forgejo must be healthy, run
  the new image, show its sign-in page and log no new errors (`[E]`). If a
  check fails, `scripts/rollback.sh` goes back to the previous image **with
  the backup made right before the update** (the Forgejo documentation does
  not promise that an older version runs on a database a newer one has
  opened; docs/operations.md "Rollback"); the failed data is kept in a
  volume of its own. The same
  version is not tried again and no further update is installed until the
  cause is solved. Dependabot PRs do not update `docs/STATUS.md`. Everything
  else – a new minor or major Forgejo version, red checks, any other change –
  waits for the maintainer's OK as before.
- **Do not pipe `gh` or `git` output** through `tail`, `head`, `grep` or
  similar, and do not hide their stderr.
- **Small steps.** Keep PRs small; `shellcheck scripts/*.sh` and
  `cp .env.example .env && docker compose config --quiet` before committing
  (delete the local `.env` afterwards unless you test locally).
- **Every PR updates `docs/STATUS.md`** (Dependabot PRs excepted): at least
  "Last updated" and what the PR changes. Work done directly on the server is recorded there too, in the
  next PR. Operations changes → `docs/operations.md`; decisions → new ADR.

## Server

- `ssh deploy@85.9.202.23`, checkout `/srv/checkermint-git`. The server also
  runs Checkermint (`/srv/checkermint`) – never touch its containers,
  volumes or files from here.
- **Without the maintainer's explicit OK, Claude runs only read-only
  commands on the server** – e.g. `docker compose ps`, `docker compose logs`,
  `docker stats --no-stream`, `git log`, `df`, `crontab -l`, listing
  `backups/`, reading `.env` keys without values. Everything that executes
  or changes something needs the OK first: `scripts/update.sh`,
  `scripts/backup.sh`, `scripts/test-restore.sh`, `scripts/restore.sh`,
  `scripts/setup-org.sh`, `scripts/create-participant.sh`, `forgejo admin`
  commands that write, `docker compose up/down/restart`, editing `.env` or the
  crontab, installing packages. An OK covers only the task it was given
  for.
- Pulling `main` on the server (`git pull --ff-only`) after a merged PR is
  fine when the PR changes only docs or scripts that are not running.

## Secrets

- Secrets only in `/srv/checkermint-git/.env` (mode 600), created by
  `scripts/create-env.sh` without printing them. The repo contains only
  `.env.example` with placeholders.
- No passwords, tokens or personal data in code, docs, issues or the chat.
  Admin tokens for the API scripts are entered at the hidden prompt.
- Backups contain `app.ini` with the secrets: mode 600, never copied
  elsewhere without the maintainer.

## Conventions

- Do not write other subdomains of checkermint.ch into this repository;
  only `checkermint.ch` and `git.checkermint.ch` appear here.
- Email addresses of accounts: `<username>@noreply.invalid`
  (docs/operations.md "Email addresses").
- Usernames of participants: their Checkermint nickname in lower case
  (`a-z`, `0-9`, `-`), no real names.
