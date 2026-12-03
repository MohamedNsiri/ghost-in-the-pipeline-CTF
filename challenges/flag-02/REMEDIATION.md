
# Flag 02 — Remediation

## Root cause

The release validator relies on network-level trust
instead of application-level access control.

## Recommended security controls

### 1. Authentication

Require authenticated service identities for all
restricted internal API endpoints.

Use short-lived service tokens or mutual TLS.

### 2. Authorization

Enforce role-based or attribute-based access control.

A developer-controlled build must not automatically
inherit permission to retrieve restricted release data.

### 3. Network segmentation

Separate developer-controlled build workers from
sensitive release-management services.

Apply least-privilege network access policies.

### 4. CI/CD isolation

Execute untrusted tests in isolated, ephemeral workers
with restricted network connectivity and credentials.

### 5. Sensitive data protection

Return only the metadata required by authorized clients.

Avoid exposing confidential audit references in
unnecessary API responses.

### 6. Monitoring

Log internal API requests, including caller identity,
requested resources and authorization decisions.

Alert on unauthorized access attempts.

## Remediation acceptance criteria

- Unauthenticated requests receive HTTP 401.
- Authenticated but unauthorized requests receive HTTP 403.
- Authorized release-management requests receive HTTP 200.
- Developer-controlled workers cannot retrieve restricted
  release metadata.
- Authorization decisions are recorded in audit logs.
