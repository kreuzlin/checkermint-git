#!/bin/sh
# Create .env with fresh secrets for Forgejo (run once on the server from the
# repo checkout). The values are generated with "forgejo generate secret"
# in a throwaway container and written straight into .env (mode 600); they
# are never printed. Refuses to overwrite an existing .env: changing
# SECRET_KEY later makes stored secrets unreadable (.env.example).
set -eu
cd "$(dirname "$0")/.."

if [ -e .env ]; then
    echo ".env exists already, nothing changed." >&2
    exit 1
fi

# The pinned image from compose.yaml (the first "image:" line).
image=$(sed -n 's/^ *image: *//p' compose.yaml | head -n 1)
test -n "$image"

generate() {
    docker run --rm --entrypoint forgejo "$image" generate secret "$1"
}

secret_key=$(generate SECRET_KEY)
internal_token=$(generate INTERNAL_TOKEN)
test -n "$secret_key"
test -n "$internal_token"

umask 077
{
    echo "# Created by scripts/create-env.sh on $(date +%Y-%m-%d). Do not commit."
    printf 'FORGEJO_SECRET_KEY=%s\n' "$secret_key"
    printf 'FORGEJO_INTERNAL_TOKEN=%s\n' "$internal_token"
} > .env.tmp
mv .env.tmp .env
echo ".env created (mode $(stat -c %a .env 2>/dev/null || stat -f %Lp .env))."
