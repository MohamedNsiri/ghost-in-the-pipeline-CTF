#!/usr/bin/env bash

set -Eeuo pipefail

echo "[*] Verifying CTF deployment..."

python3 <<'PYTHON'
import os
import base64
import subprocess
import tempfile
import urllib.request
import urllib.error
from pathlib import Path

BASE_URL = f"http://localhost:{os.environ['GITEA_PORT']}"

USERNAME = os.environ["SOLVER_USERNAME"]
PASSWORD = os.environ["SOLVER_PASSWORD"]

credentials = base64.b64encode(
    f"{USERNAME}:{PASSWORD}".encode()
).decode()


def check(endpoint, expected):

    request = urllib.request.Request(
        BASE_URL + "/api/v1" + endpoint,
        headers={
            "Authorization": f"Basic {credentials}"
        }
    )

    try:
        with urllib.request.urlopen(request, timeout=15) as response:
            status = response.status

    except urllib.error.HTTPError as error:
        status = error.code

    if status not in expected:
        raise RuntimeError(
            f"{endpoint}: unexpected HTTP {status}"
        )

    print(f"[+] {endpoint}: HTTP {status}")


# Verify solver authentication
check("/user", (200,))

# Verify authorized repositories
check("/repos/nexora/finance-app", (200,))
check("/repos/nexora/nexora-utils", (200,))
check("/repos/nexora/security-policies", (200,))

# Verify restricted repositories
check("/repos/nexora/pipeline-config", (403, 404))
check("/repos/nexora/release-history", (403, 404))

# Verify restricted administrator access
check("/admin/users", (403, 404))


# Verify Git history as the solver
with tempfile.TemporaryDirectory() as directory:

    directory = Path(directory)
    repository = directory / "finance-app"
    askpass = directory / "askpass.sh"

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
        "GIT_AUTH_USER": USERNAME,
        "GIT_AUTH_PASSWORD": PASSWORD,
        "LC_ALL": "C"
    })

    subprocess.run(
        [
            "git", "-c", "credential.helper=",
            "clone",
            f"{BASE_URL}/nexora/finance-app.git",
            str(repository)
        ],
        env=env,
        check=True,
        capture_output=True
    )

    history = subprocess.check_output(
        [
            "git", "-C", str(repository),
            "log", "--all", "-p",
            "--", "config/diagnostics.json"
        ],
        text=True
    )

    if "FLAG{git_never_forgets_7e91b2}" not in history:
        raise RuntimeError("Flag 1 is missing from Git history.")

    if (repository / "config/diagnostics.json").exists():
        raise RuntimeError("Deleted file exists in current checkout.")

    print("[+] Flag 1 is recoverable from Git history.")
    print("[+] Flag 1 is absent from the current checkout.")

print("[+] All verification checks passed.")

PYTHON
