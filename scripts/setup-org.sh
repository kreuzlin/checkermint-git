#!/bin/sh
# One-time setup of the organisation (docs/operations.md, "Organisation"):
#   - organisation VRoboT, not publicly visible
#   - team "Coaches": admin on all repositories of the organisation
#   - team "Teilnehmende": no repositories except read access to "beispiele"
#   - private repository "beispiele" with the files from examples/beispiele/
#   - COACH (default: linard) becomes a member of "Coaches"
# Needs an admin token (FORGEJO_TOKEN, asked for if unset). Stops at the
# first failed request; run it only once.
set -eu
cd "$(dirname "$0")/.."
. scripts/api.sh

COACH=${COACH:-linard}
ask_token

api POST /orgs "{\"username\":\"$FORGEJO_ORG\",\"full_name\":\"VRoboT\",\"visibility\":\"private\",\"repo_admin_change_team_access\":false}" >/dev/null

api POST "/orgs/$FORGEJO_ORG/teams" '{"name":"Coaches","description":"Coaches: verwalten alle Repos der Organisation","permission":"admin","includes_all_repositories":true,"can_create_org_repo":true,"units":["repo.code","repo.issues","repo.pulls","repo.releases","repo.wiki"]}' >/dev/null
api POST "/orgs/$FORGEJO_ORG/teams" '{"name":"Teilnehmende","description":"Kinder: lesen die Beispiele, schreiben nur im eigenen Repo","permission":"read","includes_all_repositories":false,"can_create_org_repo":false,"units":["repo.code","repo.releases"]}' >/dev/null

coaches=$(team_id Coaches)
participants=$(team_id Teilnehmende)
api PUT "/teams/$coaches/members/$COACH" >/dev/null

api POST "/orgs/$FORGEJO_ORG/repos" '{"name":"beispiele","description":"Beispielprogramme zum Herunterladen","private":true,"default_branch":"main","auto_init":false}' >/dev/null
api PUT "/teams/$participants/repos/$FORGEJO_ORG/beispiele" >/dev/null

files=""
for f in examples/beispiele/*; do
    name=$(basename "$f")
    entry="{\"operation\":\"create\",\"path\":\"$name\",\"content\":\"$(b64 "$f")\"}"
    files="${files:+$files,}$entry"
done
api POST "/repos/$FORGEJO_ORG/beispiele/contents" "{\"branch\":\"main\",\"new_branch\":\"main\",\"message\":\"Erste Beispiele\",\"files\":[$files]}" >/dev/null

echo "Done: organisation $FORGEJO_ORG, teams Coaches and Teilnehmende, repository beispiele."
