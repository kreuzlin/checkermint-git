#!/bin/sh
# Update Forgejo to the version pinned in compose.yaml on main
# (docs/operations.md "Updates"). Run on the server from the repo checkout
# after the update PR is merged; updates need the maintainer's OK first
# (CLAUDE.md). Also applies changed settings in compose.yaml.
#
# 1. git pull  2. backup (scripts/backup.sh)  3. pull the image
# 4. recreate the container  5. wait for the healthcheck (5 minutes).
# If Forgejo does not become healthy, it stops and points to the rollback.
set -eu
cd "$(dirname "$0")/.."

container() { docker compose ps -q forgejo; }

before=$(docker inspect --format '{{.Config.Image}}' "$(container)" 2> /dev/null || echo "not running")
git pull --ff-only
target=$(sed -n 's/^ *image: *//p' compose.yaml | head -n 1)
echo "Running now: $before"
echo "Target:      $target"

# The backup needs the running container (forgejo dump).
if [ "$before" != "not running" ]; then
    scripts/backup.sh
fi
docker compose pull forgejo
docker compose up -d forgejo

status=""
for _ in $(seq 1 60); do
    status=$(docker inspect --format '{{.State.Health.Status}}' "$(container)")
    [ "$status" = healthy ] && break
    sleep 5
done
docker compose ps forgejo
if [ "$status" != healthy ]; then
    echo "Forgejo is not healthy (status: $status). Last log lines:" >&2
    docker compose logs --tail 40 forgejo >&2
    echo "Rollback: docs/operations.md, section \"Rollback\". Previous image: $before" >&2
    exit 1
fi
echo "Forgejo is healthy: $target"
