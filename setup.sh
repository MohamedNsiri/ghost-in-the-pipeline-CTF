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
export JENKINS_PORT="${JENKINS_PORT_OVERRIDE:-${JENKINS_PORT:-8080}}"

export COMPOSE_PROJECT_NAME="${COMPOSE_PROJECT_NAME:-ghost-in-the-pipeline}"
export RUNTIME_DIR=".runtime/$COMPOSE_PROJECT_NAME"

mkdir -p "$RUNTIME_DIR"
chmod 700 .runtime "$RUNTIME_DIR"

# Provision Gitea
echo "[*] Starting Gitea..."
docker compose up -d gitea

bash scripts/provision-gitea.sh

# Initialize Jenkins credentials
bash scripts/init-jenkins.sh

export JENKINS_ADMIN_PASSWORD="$(
    cat "$RUNTIME_DIR/jenkins-admin.password"
)"

export GITEA_CI_PASSWORD="$(
    python3 -c '
import json
import os

with open(os.environ["RUNTIME_DIR"] + "/credentials.json") as f:
    credentials = json.load(f)

print(credentials["ci-bot"])
'
)"

if [[ -z "${GITEA_CI_PASSWORD:-}" ]]; then
    echo "[!] GITEA_CI_PASSWORD is missing."
    exit 1
else
    echo "[+] GITEA_CI_PASSWORD is initialized."
fi

# Start Jenkins
echo "[*] Starting Jenkins..."
docker compose up -d --build jenkins

# Provision Jenkins and worker
bash scripts/provision-jenkins.sh

# Verify Gitea
bash scripts/verify.sh

echo
echo "[+] CTF deployment complete."
echo "[+] Gitea: http://localhost:$GITEA_PORT"
echo "[+] Jenkins: http://localhost:$JENKINS_PORT"
echo "[+] Username: $SOLVER_USERNAME"
echo "[+] Password: $SOLVER_PASSWORD"
