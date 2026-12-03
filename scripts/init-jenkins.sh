#!/usr/bin/env bash
set -Eeuo pipefail

CREDENTIAL_FILE="$RUNTIME_DIR/jenkins-admin.password"

if [[ ! -s "$CREDENTIAL_FILE" ]]; then
    umask 077

    python3 -c 'import secrets; print(secrets.token_urlsafe(24))' \
        > "$CREDENTIAL_FILE"

    echo "[+] Jenkins administrator password generated."
else
    echo "[+] Existing Jenkins administrator password preserved."
fi

chmod 600 "$CREDENTIAL_FILE"
