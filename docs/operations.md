# Operations

How accounts are handled and where the operation of the server is described. The server
is the one of Checkermint; what runs Forgejo is in
[`server/git/`](https://github.com/kreuzlin/checkermint/tree/main/server/git) of
`kreuzlin/checkermint` (ADR 0005).

## 1. Server

Installation, updates, the way back after a failed update, backups, restore test and
restore: [docs/deployment.md, section 10](https://github.com/kreuzlin/checkermint/blob/main/docs/deployment.md#10-forgejo-git-host)
there. In short:

| What | How |
|---|---|
| State, log | `ssh checkermint checkermint-git status`, `checkermint-git logs` |
| Restore test | `checkermint-git restore-test`; the last line must be `Restore matches the live Forgejo: yes` |
| Backups | nightly at 01:30, 14 days, readable for the service account only |
| New image, changed settings | PR in `kreuzlin/checkermint`, then `pam deploy checkermint` with the maintainer's approval; a backup is made right before |

The backups contain `app.ini` **including the secrets**, all repositories and the
accounts. Off the server they are only in the UpCloud backups of the whole disk.

## 2. Accounts

Everything here is done by the maintainer.

### Email addresses

Forgejo needs an email address per account, but sends no mail
(ADR 0002). Every account gets **`<username>@noreply.invalid`**:

- `.invalid` is reserved (RFC 2606, RFC 6761) and never resolves, so a mail
  to it can never be delivered, whatever DNS records exist;
- it is not a name under checkermint.ch, where a wildcard record or a later
  record could make a name resolve and receive mail;
- no real addresses of children or coaches are stored.

### Admin account

Created once by the maintainer on 2026-11-29. Should it ever be needed again, as `linard`
on the server, so that the one-time password appears only in that terminal:

```bash
sudo docker exec checkermint-git-forgejo-1 forgejo admin user create --admin --username linard --email linard@noreply.invalid --random-password --must-change-password
```

### API token for the script

`create-participant.sh` needs an admin token. Create it in Forgejo: avatar →
**Einstellungen** → **Anwendungen**, section **Neuer Zugangstoken**: a name, permissions
`admin`, `organization` and `repository` with read and write. Paste it at the hidden
prompt of the script. Delete the token afterwards on the same page (**Löschen**).

### Organisation

The organisation **VRoboT** (private) was made once, on 2026-11-29: the team **Coaches**
(admin on all repositories of the organisation), the team **Teilnehmende** (only read
access to `beispiele`) and the private repository **beispiele** with the files of
`examples/beispiele/`. Further coaches: create an account under Administration →
Benutzerkonten, then Organisation → Teams → Coaches → add member.

### Accounts for participants

Per child, with the Checkermint nickname in lower case:

```bash
ssh -t linard@<server> sudo -u checkermint-run /usr/local/lib/checkermint-git/create-participant.sh <nickname>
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

Forgejo sends no mail. A new one-time password that must be changed at the next sign-in,
shown once, to hand over on paper:

```bash
ssh -t linard@<server> sudo -u checkermint-run /usr/local/lib/checkermint-git/new-password.sh <nickname>
```

Without the server: avatar → **Administration** → **Benutzerkonten** → edit
the account → **Passwort** → **Benutzerkonto aktualisieren**; the child then
sets an own password under Einstellungen → Konto.

### Removing an account

Administration → Benutzerkonten → edit the account → **Benutzerkonto
löschen** (delete the repository `VRoboT/<nickname>` first, or transfer it).
The maintainer decides (CLAUDE.md).
