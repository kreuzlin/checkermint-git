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
4. `gh pr list --state open`
5. `gh issue list --state open`
6. `gh run list --limit 10`
7. Live state (read-only): `ssh checkermint checkermint-git status`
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
  tag and digest (ADR 0004); SQLite; settings as `FORGEJO__…` variables (ADR 0002).
- Docker Compose, project name `checkermint-git`. The Compose file, the scripts and the
  fixed command are in `server/git/` of `kreuzlin/checkermint` (ADR 0005); this
  repository holds no file that runs on the server.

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
  - Ask the maintainer once, early, only for what nobody has decided yet and what is
    irreversible or a matter of trust: creating, changing or deleting accounts, teams,
    repositories or permissions in Forgejo, new rights, costs, messages to third
    parties, changes that weaken a control, check or backup.
- **Updates of Forgejo** come as Dependabot PRs in `kreuzlin/checkermint`
  (`server/git/compose.yaml`) and go live with a deploy of the machine there, which the
  maintainer approves each time. Dependabot PRs here are only for actions; patch and
  minor versions are merged once the checks are green.
- **Do not pipe `gh` or `git` output** through `tail`, `head`, `grep` or
  similar, and do not hide their stderr.
- **Small steps.** Keep PRs small.
- **Every PR updates `docs/STATUS.md`** (Dependabot PRs excepted): at least
  "Last updated" and what the PR changes. Work done directly on the server is recorded there too, in the
  next PR. Operations changes → `docs/operations.md`; decisions → new ADR.

## Server

- `ssh checkermint` (user `claude`): `checkermint-git status`, `checkermint-git
  restore-test`, `checkermint-git logs`. Everything else there needs the maintainer's
  approval for each change (`pam deploy checkermint`, `pam run checkermint`); the rules
  are in `kreuzlin/checkermint`, CLAUDE.md, "Code and machine".
- Accounts are made by the maintainer (docs/operations.md, section 2).

## Secrets

- The two secrets of Forgejo are only on the server, for root and the service account.
  Claude never reads them or a backup, not even through an approved script.
- No passwords, tokens or personal data in code, docs, issues or the chat.
- **This repository is public.** No weaknesses, no addresses of private networks, no
  reports and nothing about other machines of the maintainer.

## Conventions

- Do not write other subdomains of checkermint.ch into this repository;
  only `checkermint.ch` and `git.checkermint.ch` appear here.
- Email addresses of accounts: `<username>@noreply.invalid`
  (docs/operations.md "Email addresses").
- Usernames of participants: their Checkermint nickname in lower case
  (`a-z`, `0-9`, `-`), no real names.
