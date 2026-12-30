#!/bin/sh
# Go back to the previous Forgejo version after a failed update
# (docs/operations.md "Rollback"):
#   scripts/rollback.sh backups/forgejo-<made by update.sh>.tar.gz <previous image>
#
# The Forgejo documentation gives no guarantee that an older version runs on
# a database that a newer one has opened; its way back is the backup made
# right before the update. So this script:
#   1. stops Forgejo and copies its data volume into a new volume
#      <volume>_failed-<time>, which is kept (nothing of the failed state is
#      lost; remove it by hand once the cause is known);
#   2. removes the data volume and restores the backup into it
#      (scripts/restore.sh);
#   3. sets the previous image in compose.yaml (the checkout is then
#      changed on purpose: it shows that the server does not run main) and
#      starts Forgejo; waits up to 5 minutes for the healthcheck.
# Changes made in Forgejo after the backup are only in the kept volume.
# The compose project and the volume come from compose.yaml (and
# COMPOSE_PROJECT_NAME), so the same script is tested on a throwaway copy.
set -eu
cd "$(dirname "$0")/.."

if [ $# -ne 2 ]; then
    echo "Usage: $0 <backup.tar.gz> <previous image>" >&2
    exit 2
fi
dump=$1
previous=$2
test -f "$dump"
tar -tzf "$dump" forgejo-db.sql app.ini > /dev/null
case $previous in
    *forgejo/forgejo:*) ;;
    *) echo "Not a Forgejo image: $previous" >&2; exit 2 ;;
esac
docker image inspect "$previous" > /dev/null 2>&1 || docker pull -q "$previous" > /dev/null

# Not during a restore test (it holds the same lock); wait up to 10 minutes.
exec 9< backups
flock -w 600 9 || { echo "A restore test is still running, nothing changed" >&2; exit 1; }

volume=$(docker compose config --format json | python3 -c '
import json, sys
print(json.load(sys.stdin)["volumes"]["forgejo_data"]["name"])
')
kept="${volume}_failed-$(date +%Y%m%d-%H%M%S)"
# As root in a throwaway container: the copy keeps owners and modes.
count() {
    docker run --rm --network none --user 0 -v "$1":/v:ro --entrypoint sh \
        "$previous" -c 'find /v | wc -l'
}
incomplete() {
    docker volume rm "$kept" > /dev/null 2>&1 || true
    echo "Copying the data failed; the data volume is untouched." >&2
    echo "Start Forgejo again with: docker compose start forgejo" >&2
    exit 1
}

echo "Stopping Forgejo; keeping its data in volume $kept"
docker compose stop forgejo
docker volume create "$kept" > /dev/null
docker run --rm --network none --user 0 -v "$volume":/from:ro -v "$kept":/to \
    --entrypoint sh "$previous" -c 'cp -a /from/. /to/' || incomplete
[ "$(count "$volume")" = "$(count "$kept")" ] || incomplete

docker compose rm -f -s forgejo
docker volume rm "$volume" > /dev/null
sed -i "0,/^\( *image: *\).*/s||\1$previous|" compose.yaml
scripts/restore.sh "$dump" "$volume"
docker compose up -d forgejo

status=""
for _ in $(seq 1 60); do
    status=$(docker inspect --format '{{.State.Health.Status}}' \
        "$(docker compose ps -q forgejo)" 2> /dev/null || echo "not running")
    [ "$status" = healthy ] && break
    sleep 5
done
docker compose ps forgejo
if [ "$status" != healthy ]; then
    echo "Forgejo is not healthy after the rollback (status: $status)." >&2
    docker compose logs --tail 40 forgejo >&2
    exit 1
fi
echo "Rolled back to $previous with $dump. The failed state is in volume $kept."
echo "compose.yaml now differs from main: see docs/operations.md \"Rollback\"."
