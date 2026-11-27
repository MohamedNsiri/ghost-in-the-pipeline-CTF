#!/usr/bin/env bash

set -Eeuo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."

export COMPOSE_PROJECT_NAME="${COMPOSE_PROJECT_NAME:-ghost-in-the-pipeline}"

echo "[!] WARNING: This will permanently delete:"
echo "    - CTF containers"
echo "    - CTF Docker volumes"
echo "    - CTF databases"
echo "    - Generated credentials"
echo "    - Player progress"
echo
echo "Target project: $COMPOSE_PROJECT_NAME"
echo

read -r -p "Type the project name to confirm: " CONFIRM

if [ "$CONFIRM" != "$COMPOSE_PROJECT_NAME" ]; then
    echo "[*] Reset cancelled."
    exit 0
fi

docker compose down --volumes --remove-orphans

rm -rf -- ".runtime/$COMPOSE_PROJECT_NAME"

echo "[+] CTF environment removed."
echo "[*] Recreating challenge..."

exec ./setup.sh
