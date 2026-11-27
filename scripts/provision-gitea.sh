#!/usr/bin/env bash

set -Eeuo pipefail

echo "[*] Waiting for Gitea on port $GITEA_PORT..."

READY=false

for attempt in $(seq 1 60); do

    STATUS=$(curl -s --max-time 3 \
        -o /dev/null \
        -w "%{http_code}" \
        "http://127.0.0.1:$GITEA_PORT/api/v1/version" || true)

    if [[ "$STATUS" == "200" || "$STATUS" == "403" ]]; then
        READY=true
        echo "[+] Gitea is ready (HTTP $STATUS)."
        break
    fi

    echo "[*] Attempt $attempt/60 - HTTP $STATUS"
    sleep 2

done

if [ "$READY" != "true" ]; then
    echo "[!] Gitea failed to initialize."
    exit 1
fi

python3 <<'PYTHON'
import os
import json
import base64
import secrets
import subprocess
import tempfile
import urllib.request
import urllib.error
from pathlib import Path

BASE_URL = f"http://localhost:{os.environ['GITEA_PORT']}"
API_URL = f"{BASE_URL}/api/v1"

RUNTIME = Path(os.environ["RUNTIME_DIR"])
CREDENTIALS = RUNTIME / "credentials.json"

ADMIN = "security.admin"
SOLVER = os.environ["SOLVER_USERNAME"]

# Generate persistent lab credentials
if CREDENTIALS.exists():
    passwords = json.loads(CREDENTIALS.read_text())
else:
    passwords = {
        ADMIN: secrets.token_urlsafe(24),
        SOLVER: os.environ["SOLVER_PASSWORD"],
        "sarah.lead": secrets.token_urlsafe(24),
        "marc.devops": secrets.token_urlsafe(24),
        "ci-bot": secrets.token_urlsafe(24)
    }

    CREDENTIALS.write_text(json.dumps(passwords, indent=4))
    CREDENTIALS.chmod(0o600)


# Execute Gitea CLI commands
def gitea(*args):
    return subprocess.run(
        [
            "docker", "compose", "exec", "-T",
            "gitea", "gitea",
            "--config", "/etc/gitea/app.ini",
            *args
        ],
        check=True,
        capture_output=True,
        text=True
    )


# Make authenticated API requests
def api(method, endpoint, data=None, allowed=(200, 201, 204)):
    credentials = f"{ADMIN}:{passwords[ADMIN]}"
    token = base64.b64encode(credentials.encode()).decode()

    request = urllib.request.Request(
        API_URL + endpoint,
        data=json.dumps(data).encode() if data is not None else None,
        headers={
            "Authorization": f"Basic {token}",
            "Content-Type": "application/json",
            "Accept": "application/json"
        },
        method=method
    )

    try:
        with urllib.request.urlopen(request, timeout=30) as response:
            status = response.status
            body = response.read().decode()

    except urllib.error.HTTPError as error:
        status = error.code
        body = error.read().decode()

    if status not in allowed:
        raise RuntimeError(
            f"{method} {endpoint}: HTTP {status}: {body}"
        )

    return status, json.loads(body) if body else None


# Create administrator
print("[*] Configuring administrator...")

status, user = api(
    "GET", "/user",
    allowed=(200, 401, 403)
)

if status != 200:
    try:
        gitea(
            "admin", "user", "create",
            "--username", ADMIN,
            "--password", passwords[ADMIN],
            "--email", "security.admin@nexora.test",
            "--admin",
            "--must-change-password=false"
        )
    except subprocess.CalledProcessError:
        raise RuntimeError(
            "Administrator creation failed. "
            "An existing deployment may have different credentials."
        )

status, user = api("GET", "/user")

if not user.get("is_admin"):
    raise RuntimeError("Provisioning account is not an administrator.")

print("[+] Administrator ready.")


# Create corporate users
users = {
    SOLVER: "Alex Morgan",
    "sarah.lead": "Sarah Mitchell",
    "marc.devops": "Marc Laurent",
    "ci-bot": "CI Automation"
}

for username, fullname in users.items():

    status, _ = api(
        "GET",
        f"/users/{username}",
        allowed=(200, 404)
    )

    if status == 404:
        api("POST", "/admin/users", {
            "username": username,
            "full_name": fullname,
            "email": f"{username}@nexora.test",
            "password": passwords[username],
            "must_change_password": False,
            "send_notify": False
        })

    print(f"[+] User ready: {username}")


# Create corporate organization
ORG = "nexora"

status, _ = api(
    "GET",
    f"/orgs/{ORG}",
    allowed=(200, 404)
)

if status == 404:
    api("POST", "/orgs", {
        "username": ORG,
        "full_name": "Nexora Technologies",
        "description": "Internal corporate Git infrastructure",
        "visibility": "private"
    })

print("[+] Organization ready: nexora")


# Create private repositories
repositories = [
    "finance-app",
    "nexora-utils",
    "pipeline-config",
    "security-policies",
    "release-history"
]

for repository in repositories:

    status, _ = api(
        "GET",
        f"/repos/{ORG}/{repository}",
        allowed=(200, 404)
    )

    if status == 404:
        api("POST", f"/orgs/{ORG}/repos", {
            "name": repository,
            "private": True,
            "auto_init": False,
            "default_branch": "main"
        })

    print(f"[+] Repository ready: {repository}")


# Define corporate teams and permissions
teams = {
    "Engineering": {
        "permission": "write",
        "members": [SOLVER, "sarah.lead"],
        "repositories": [
            "finance-app",
            "nexora-utils"
        ]
    },
    "DevOps": {
        "permission": "write",
        "members": ["marc.devops", "ci-bot"],
        "repositories": [
            "finance-app",
            "nexora-utils",
            "pipeline-config",
            "release-history"
        ]
    },
    "Compliance": {
        "permission": "read",
        "members": [
            SOLVER,
            "sarah.lead",
            "marc.devops"
        ],
        "repositories": [
            "security-policies"
        ]
    }
}

_, existing_teams = api("GET", f"/orgs/{ORG}/teams")

team_ids = {
    team["name"]: team["id"]
    for team in existing_teams
}

for name, configuration in teams.items():

    if name not in team_ids:

        _, team = api("POST", f"/orgs/{ORG}/teams", {
            "name": name,
            "permission": configuration["permission"],
            "includes_all_repositories": False,
            "can_create_org_repo": False,
            "units": [
                "repo.code",
                "repo.issues",
                "repo.pulls"
            ]
        })

        team_ids[name] = team["id"]

    team_id = team_ids[name]

    # Assign team members
    for member in configuration["members"]:
        api(
            "PUT",
            f"/teams/{team_id}/members/{member}"
        )

    # Assign repositories
    for repository in configuration["repositories"]:
        api(
            "PUT",
            f"/teams/{team_id}/repos/{ORG}/{repository}"
        )

    print(f"[+] Team configured: {name}")


# Import the vulnerable Git history
print("[*] Importing finance-app bundle...")

bundle = Path(
    "repositories/bundles/finance-app.bundle"
).resolve()

if not bundle.is_file():
    raise RuntimeError("Finance application bundle is missing.")

_, repository = api("GET", f"/repos/{ORG}/finance-app")

if repository.get("empty", False):

    with tempfile.TemporaryDirectory() as directory:

        directory = Path(directory)
        clone = directory / "finance-app"
        askpass = directory / "askpass.sh"

        # Supply Git credentials without embedding them in URLs
        askpass.write_text(
            '#!/bin/sh\n'
            'case "$1" in\n'
            '  *Username*) printf "%s\\n" "$GIT_AUTH_USER" ;;\n'
            '  *) printf "%s\\n" "$GIT_AUTH_PASSWORD" ;;\n'
            'esac\n'
        )

        askpass.chmod(0o700)

        env = os.environ.copy()
        env.update({
            "GIT_ASKPASS": str(askpass),
            "GIT_TERMINAL_PROMPT": "0",
            "GIT_AUTH_USER": ADMIN,
            "GIT_AUTH_PASSWORD": passwords[ADMIN],
            "LC_ALL": "C"
        })

        subprocess.run(
            ["git", "clone", "--mirror", str(bundle), str(clone)],
            check=True
        )

        subprocess.run(
            [
                "git", "-C", str(clone),
                "-c", "credential.helper=",
                "push",
                f"{BASE_URL}/{ORG}/finance-app.git",
                "refs/heads/main:refs/heads/main"
            ],
            env=env,
            check=True
        )

    print("[+] Finance application history imported.")

else:
    print("[+] Finance application already populated.")

print("[+] Gitea provisioning complete.")

PYTHON
