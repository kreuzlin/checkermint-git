#!/bin/sh
# Nightly backup of Forgejo (docs/operations.md "Backups"). Run by
# cron of the user deploy at 01:30, before the Checkermint backup (02:00)
# and the UpCloud disk backup (02:15):
#   30 1 * * * cd /srv/checkermint-git && scripts/backup.sh
#
# Writes backups/forgejo-YYYY-MM-DD-HHMMSS.tar.gz (mode 600) with
# "forgejo dump": repositories, the database as SQL (forgejo-db.sql) and a
# file copy, app.ini (with the secrets), avatars and attachments. Keeps the
# last KEEP_DAYS days (default 14). Logs, search indexes and cached archives
# are left out; Forgejo rebuilds them.
set -eu
cd "${APP_DIR:-$(dirname "$0")/..}"

KEEP_DAYS="${KEEP_DAYS:-14}"
umask 077
mkdir -p backups

file="backups/forgejo-$(date +%Y-%m-%d-%H%M%S).tar.gz"
trap 'rm -f "$file.tmp"' EXIT
# forgejo dump fails while no repository exists yet (the folder is created
# with the first repository).
docker compose exec -T forgejo mkdir -p /var/lib/gitea/git/repositories
docker compose exec -T forgejo forgejo dump --type tar.gz --file - \
    --skip-log --skip-index --skip-repo-archives --quiet > "$file.tmp"
# An empty or broken archive must not replace a good one.
tar -tzf "$file.tmp" forgejo-db.sql app.ini > /dev/null
mv "$file.tmp" "$file"
find backups -name 'forgejo-*.tar.gz' -mtime +"$KEEP_DAYS" -delete
echo "Backup written: $file ($(du -h "$file" | cut -f1))"
