#!/usr/bin/env bash

set -Eeuo pipefail

BASE_URL="http://127.0.0.1:$JENKINS_PORT"

echo "[*] Waiting for Jenkins..."

READY=false

for attempt in $(seq 1 90); do

    STATUS=$(curl -s --max-time 3 \
        -o /dev/null \
        -w "%{http_code}" \
        "$BASE_URL/login" || true)

    if [[ "$STATUS" == "200" ]]; then
        READY=true
        break
    fi

    echo "[*] Attempt $attempt/90 - HTTP $STATUS"
    sleep 2

done

if [[ "$READY" != "true" ]]; then
    echo "[!] Jenkins initialization failed."
    exit 1
fi

echo "[+] Jenkins is ready."

# Check administrator and solver authentication
python3 <<'PY'
import os
import json
import base64
import urllib.request

base = "http://127.0.0.1:" + os.environ["JENKINS_PORT"]

accounts = [
    ("security.admin", os.environ["JENKINS_ADMIN_PASSWORD"]),
    (os.environ["SOLVER_USERNAME"], os.environ["SOLVER_PASSWORD"])
]

for username, password in accounts:
    token = base64.b64encode(
        f"{username}:{password}".encode()
    ).decode()

    request = urllib.request.Request(
        base + "/whoAmI/api/json",
        headers={"Authorization": "Basic " + token}
    )

    with urllib.request.urlopen(request, timeout=10) as response:
        data = json.load(response)

    if not data.get("authenticated") or data.get("name") != username:
        raise RuntimeError(f"Authentication failed: {username}")

    print(f"[+] Jenkins authentication verified: {username}")
PY

# Initialize worker
SECRET_FILE="$RUNTIME_DIR/jenkins-agent.secret"

if [[ ! -s "$SECRET_FILE" ]]; then
    echo "[*] Initial worker enrollment required."
    echo "[*] Open $BASE_URL/computer/python-build-worker/"

    read -rsp "Enter the agent secret: " AGENT_SECRET
    echo

    if [[ -z "$AGENT_SECRET" ]]; then
        echo "[!] Empty agent secret."
        exit 1
    fi

    umask 077
    printf '%s' "$AGENT_SECRET" > "$SECRET_FILE"
    unset AGENT_SECRET
fi

chmod 600 "$SECRET_FILE"

export JENKINS_AGENT_SECRET="$(cat "$SECRET_FILE")"

echo "[*] Starting build worker..."

docker compose up -d --build --no-deps build-worker

# Verify worker connection
python3 <<'PY'
import os
import json
import time
import base64
import urllib.request

base = "http://127.0.0.1:" + os.environ["JENKINS_PORT"]

token = base64.b64encode(
    ("security.admin:" + os.environ["JENKINS_ADMIN_PASSWORD"]).encode()
).decode()

url = base + "/computer/python-build-worker/api/json"

for attempt in range(60):
    request = urllib.request.Request(
        url,
        headers={"Authorization": "Basic " + token}
    )

    with urllib.request.urlopen(request, timeout=10) as response:
        data = json.load(response)

    if data.get("offline") is False:
        print("[+] Build worker is online.")
        break

    print("[*] Waiting for build worker...")
    time.sleep(2)
else:
    raise RuntimeError("Build worker failed to connect")
PY

echo "[+] Jenkins provisioning complete."
