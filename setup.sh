#!/usr/bin/env bash

set -Eeuo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"

echo "[*] Ghost in the Pipeline - CTF Setup"

# Check dependencies
for cmd in docker git curl python3; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "[!] Missing dependency: $cmd"
        exit 1
    fi
done

docker compose version >/dev/null
docker info >/dev/null

# Initialize environment
if [ ! -f .env ]; then
    cp .env.example .env
    chmod 600 .env
fi

set -a
source .env
set +a

export GITEA_PORT="${GITEA_PORT_OVERRIDE:-$GITEA_PORT}"
export COMPOSE_PROJECT_NAME="${COMPOSE_PROJECT_NAME:-ghost-in-the-pipeline}"

# Separate runtime credentials for each deployment
export RUNTIME_DIR=".runtime/$COMPOSE_PROJECT_NAME"

mkdir -p "$RUNTIME_DIR"
chmod 700 .runtime "$RUNTIME_DIR"

# Start infrastructure
echo "[*] Starting Docker infrastructure..."
docker compose up -d gitea

# Provision and verify
bash scripts/provision-gitea.sh
bash scripts/verify.sh

echo
echo "[+] CTF deployment complete."
echo "[+] URL: http://localhost:$GITEA_PORT"
echo "[+] Username: $SOLVER_USERNAME"
echo "[+] Password: $SOLVER_PASSWORD"
