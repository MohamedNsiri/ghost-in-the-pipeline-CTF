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

## Flag 2 — Broken Trust

**Category:** CI/CD security and authorization

Status: Under development.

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
