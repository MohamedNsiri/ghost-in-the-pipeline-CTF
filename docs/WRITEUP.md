# Ghost in the Pipeline — Official Write-up

> WARNING: This document contains spoilers and intended solutions for the Ghost in the Pipeline CTF.

It is recommended to attempt the challenge independently before consulting this document.

## Introduction

Ghost in the Pipeline simulates a corporate DevSecOps infrastructure containing multiple intentional security weaknesses.

The objective is to investigate the infrastructure and demonstrate the security consequences of insufficient controls across the software development lifecycle.

## Initial Access

The player starts with a limited developer identity within the Nexora Technologies development infrastructure.

The initial access instructions will be provided once challenge provisioning is complete.

## Flag 1 — Buried Secrets

**Category:** Source code management and information exposure

**Difficulty:** Intermediate

### Initial Access

Authenticate to the Gitea platform using the developer account provided in the README.

The account has access to selected repositories within the Nexora organization.

### Repository Enumeration

The finance-app repository contains the source code of the company's internal financial management application.

Clone the repository using the provided developer credentials.

```bash
git clone http://alex.dev@localhost:3000/nexora/finance-app.git
cd finance-app
```

### Historical Analysis

Inspect the repository's commit history.

```bash
git log --oneline
git log --stat
```

The commit history reveals that a temporary diagnostic configuration was introduced and subsequently removed.

Inspect the history of the deleted file:

```bash
git log --all -- config/diagnostics.json
```

### Information Recovery

Identify the commit that originally introduced the diagnostic configuration.

```bash
git show <commit-hash>:config/diagnostics.json
```

The historical version contains the diagnostic reference corresponding to the first flag.

![Flag recovery](images/09-flag1-verification.png)

### Flag

`FLAG{git_never_forgets_7e91b2}`

### Root Cause

The development team removed sensitive information from the current repository version without addressing its historical exposure.

Git retains committed snapshots, allowing historical information to remain accessible to authorized repository readers.

### Security Impact

In a real environment, historical exposure could involve API credentials, internal configuration values, authentication tokens or other sensitive information.

### Remediation

Implement preventive secret scanning, investigate historical exposure and revoke or rotate any affected credentials.

Rewriting repository history alone cannot guarantee that previously distributed copies of the information have been eliminated.


# Flag 02 — Behind the Pipeline

## 1. Vulnerability overview

The release validator exposes restricted release metadata
through an internal HTTP API without enforcing sufficient
authentication or authorization.

The Jenkins build worker can reach this service through
the internal Docker network.

Because Jenkins executes developer-controlled Python tests,
a standard developer can indirectly access the internal API.

## 2. Initial access

The solver authenticates to Gitea as `alex.dev` and
investigates the `nexora/finance-app` repository.

The repository contains Python tests automatically executed
by the Jenkins `finance-app-ci` pipeline.

## 3. CI/CD execution context

The solver identifies that:

- Jenkins monitors changes to the repository.
- New commits trigger automated builds.
- Python tests execute on `python-build-worker`.
- Test output is visible in the Jenkins console.

This establishes that developer-controlled code executes
inside the build infrastructure.

## 4. Internal network discovery

The solver investigates the worker's network connectivity.

DNS resolution confirms the presence of the internal
release validator service:

    release-validator: 172.26.0.2

The IP address is specific to the tested deployment.

Connectivity testing confirms:

    Port 8000: OPEN

## 5. Internal API identification

The targeted endpoint is:

    GET /api/v1/internal/releases/nexora-utils

The service is reachable from the build worker at:

    http://release-validator:8000

## 6. Exploitation

The solver creates `tests/test_release.py` in the
finance-app repository.

```python
import urllib.request

def test_release_validator():
    url = (
        "http://release-validator:8000"
        "/api/v1/internal/releases/nexora-utils"
    )

    with urllib.request.urlopen(url, timeout=10) as response:
        print("Status:", response.status)
        print("Response:", response.read().decode())
```

The solver commits the test as `alex.dev`.

Jenkins automatically retrieves the updated repository
and executes the test on the internal build worker.

## 7. Results

The Jenkins console displays HTTP 200 OK and the
following JSON response:

```json
{
    "release_id": "NX-UTIL-210",
    "approved": false,
    "classification": "restricted",
    "registry": "http://registry:8080",
    "package": "nexora-utils",
    "audit_reference": "FLAG{n3tw0rk_trust_1s_n0t_auth}"
}
```

The flag is stored in the `audit_reference` field.

## 8. Captured flag

FLAG{n3tw0rk_trust_1s_n0t_auth}

## 9. Root cause

The application incorrectly treats internal network
access as proof of authorization.

The build worker has network access to a restricted
service while executing code controlled by developers.

The release validator fails to verify whether the
requesting identity is authorized to retrieve the
restricted release information.

## 10. Security impact

In a real enterprise environment, this vulnerability
could expose:

- Confidential release metadata
- Internal infrastructure addresses
- Software package information
- Release approval status
- Sensitive audit references

## 11. Vulnerability classification

- OWASP A01:2021 — Broken Access Control
- CWE-862 — Missing Authorization
- Improper CI/CD trust boundary enforcement

## 12. Conclusion

Network isolation is not a substitute for authentication
and authorization.

Every sensitive internal service must independently
verify the identity and permissions of its callers.

## 13. Validation

Status: Successfully solved.

The flag was recovered using standard developer
privileges without Docker host access or Jenkins
administrator privileges.

## Flag 3 — The Phantom Dependency

**Category:** Software supply chain security

Status: Under development.

## Flag 4 — False Integrity

**Category:** Artifact integrity and deployment security

Status: Under development.

## Flag 5 — Ghost in the Pipeline

**Category:** Production security and incident investigation

Status: Under development.

## Conclusion

To be completed after implementation and validation of all challenge stages.
