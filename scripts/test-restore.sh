#!/bin/sh
# Restore test (docs/operations.md "Restore test"); changes nothing on the
# live Forgejo:
#   scripts/test-restore.sh [backups/forgejo-....tar.gz]   (default: newest)
#
# Restores the backup into a throwaway volume, starts a throwaway Forgejo
# container on it (no network, no ports), waits for its healthcheck and
# compares users and the branches of every repository with the live
# instance. Container and volume are removed afterwards in every case.
# The last line must read "Restore matches the live Forgejo: yes".
set -eu
cd "$(dirname "$0")/.."

dump=${1:-$(find backups -name 'forgejo-*.tar.gz' | sort | tail -n 1)}
test -n "$dump"
image=$(sed -n 's/^ *image: *//p' compose.yaml | head -n 1)

name="forgejo-restore-test-$$"
volume="$name"
cleanup() {
    docker rm -f -v "$name" > /dev/null 2>&1 || true
    docker volume rm "$volume" > /dev/null 2>&1 || true
}
trap cleanup EXIT

echo "Backup: $dump"
scripts/restore.sh "$dump" "$volume"

# The restored app.ini carries all settings and secrets of the backup.
docker run -d --name "$name" --network none -v "$volume":/var/lib/gitea \
    --memory 512m "$image" > /dev/null

ok=""
for _ in $(seq 1 60); do
    if docker exec "$name" curl -fsS -o /dev/null http://localhost:3000/api/healthz 2> /dev/null; then
        ok=1
        break
    fi
    sleep 2
done
if [ -z "$ok" ]; then
    echo "Restored Forgejo did not become healthy:" >&2
    docker logs --tail 30 "$name" >&2
    exit 1
fi
echo "Restored Forgejo is healthy."

# users: name and admin flag; repositories: every branch with its commit.
state() {
    $1 forgejo admin user list | awk 'NR > 1 { print "user", $2, $5 }'
    # shellcheck disable=SC2016 # expanded inside the container
    $1 sh -c 'cd /var/lib/gitea/git/repositories && for r in */*.git; do
        [ -d "$r" ] || continue
        git -C "$r" for-each-ref --format="repo $r %(refname) %(objectname)" refs/heads refs/tags
    done'
}
live=$(state "docker compose exec -T forgejo")
restored=$(state "docker exec $name")

echo "Live:     $(printf '%s\n' "$live" | grep -c '^user') users, $(printf '%s\n' "$live" | grep '^repo' | cut -d' ' -f2 | sort -u | wc -l | tr -d ' ') repositories"
echo "Restored: $(printf '%s\n' "$restored" | grep -c '^user') users, $(printf '%s\n' "$restored" | grep '^repo' | cut -d' ' -f2 | sort -u | wc -l | tr -d ' ') repositories"
if [ "$live" = "$restored" ]; then
    echo "Restore matches the live Forgejo: yes"
else
    echo "Differences (< live, > restored):"
    printf '%s\n' "$live" > "/tmp/$name.live"
    printf '%s\n' "$restored" > "/tmp/$name.restored"
    diff "/tmp/$name.live" "/tmp/$name.restored" || true
    rm -f "/tmp/$name.live" "/tmp/$name.restored"
    echo "Restore matches the live Forgejo: no"
    exit 1
fi
