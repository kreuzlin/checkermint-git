---
description: Session start routine – bring the local repo up to date and report the state of the club's Forgejo from git, GitHub and the server
---

Run the session start routine from CLAUDE.md ("Session start") and report the
result to the maintainer **in German**.

Rules: show `gh` and `git` output unfiltered (no `tail`, `head`, `grep`, no
hidden stderr). If a step fails, report the error and continue with the next
step. Do not change anything (no commits, merges, server commands that write)
– this is read-only except for switching to `main` and pulling.

1. Local repo:
   - `git status --short` – if there are uncommitted changes, stop here and
     ask the maintainer before switching branches.
   - `git switch main && git pull`
2. Read `docs/STATUS.md`.
3. `git log --oneline -15`
4. `gh pr list --state open`
5. `gh issue list --state open`
6. `gh run list --limit 10`
7. Server (read-only):
   - `ssh deploy@85.9.202.23 'cd /srv/checkermint-git && git log --oneline -1 && docker compose ps && ls -la backups'`
   - Compare the server's commit with `git rev-parse origin/main`.
   - `curl -s -o /dev/null -w "%{http_code}\n" https://git.checkermint.ch/`
     (`303` is correct).

Then summarise in German, short:
- what runs on the server (commit, Forgejo version, health) and whether it
  matches `main`,
- the last backup (date of the newest file in `backups/`),
- open PRs (Dependabot update PRs need the maintainer's OK), failed CI runs,
- open issues grouped by who has to act,
- anything in `docs/STATUS.md` that contradicts what you found,
- a suggestion for what to do next.
