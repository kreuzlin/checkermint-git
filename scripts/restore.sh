#!/bin/sh
# Restore a backup from scripts/backup.sh into an EMPTY Docker volume
# (docs/operations.md "Restore"):
#   scripts/restore.sh backups/forgejo-....tar.gz <volume>
#
# Builds a fresh SQLite database from forgejo-db.sql (the consistent SQL
# dump, not the file copy of the live database), then copies data and
# repositories into the volume with a throwaway container of the Forgejo
# image (no network). Refuses volumes that already contain files, so it
# cannot overwrite live data by mistake.
set -eu
cd "$(dirname "$0")/.."

if [ $# -ne 2 ]; then
    echo "Usage: $0 <backup.tar.gz> <empty volume>" >&2
    exit 2
fi
dump=$1
volume=$2
test -f "$dump"

image=$(sed -n 's/^ *image: *//p' compose.yaml | head -n 1)
test -n "$image"

work=$(mktemp -d "${TMPDIR:-/tmp}/forgejo-restore.XXXXXX")
trap 'rm -rf "$work"' EXIT
umask 077

tar -xzf "$dump" -C "$work"
test -f "$work/forgejo-db.sql"

# Fresh database from the SQL dump (python3 has SQLite built in).
rm -f "$work"/data/data/forgejo.db "$work"/data/data/forgejo.db-wal "$work"/data/data/forgejo.db-shm
python3 - "$work/forgejo-db.sql" "$work/data/data/forgejo.db" <<'EOF'
import sqlite3, sys
sql, db = sys.argv[1], sys.argv[2]
con = sqlite3.connect(db)
with open(sql, encoding="utf-8") as f:
    con.executescript(f.read())
con.commit()
con.close()
EOF

docker volume create "$volume" > /dev/null
# Copy as the Forgejo user (1000) into the volume, only if it is empty.
mkdir -p "$work/repos"
tar -C "$work" -cf - data repos | docker run -i --rm --network none \
    -v "$volume":/var/lib/gitea --entrypoint sh "$image" -c '
        set -e
        if [ -n "$(ls -A /var/lib/gitea)" ]; then
            echo "Volume is not empty, nothing restored." >&2
            exit 1
        fi
        mkdir -p /tmp/r /var/lib/gitea/git/repositories
        tar -xf - -C /tmp/r
        cp -a /tmp/r/data/. /var/lib/gitea/
        cp -a /tmp/r/repos/. /var/lib/gitea/git/repositories/
    '
echo "Restored $dump into volume $volume."
