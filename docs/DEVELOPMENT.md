# Ghost in the Pipeline — Development Documentation

## 1. Project Objectives

The objective is to develop an advanced DevSecOps CTF that simulates a corporate software development infrastructure.

The environment is designed around the following principles:

- Reproducible containerized infrastructure.
- Multiple interconnected security challenges.
- Realistic corporate development workflows.
- Network segmentation.
- Persistent service configuration.
- Minimal host dependencies.
- Isolation from external infrastructure.

## 2. Development Environment

The initial development environment uses Windows with Windows Subsystem for Linux (WSL) and Docker.

Docker was verified using:

```bash
docker run --rm hello-world
```

Successful execution confirmed that:

- The Docker client can communicate with the Docker daemon.
- Docker can retrieve container images.
- Containers can be created and executed successfully.

The project is stored inside the WSL Linux filesystem to avoid potential performance and filesystem permission issues associated with Windows-mounted directories.

## 3. Project Structure

The project is organized as follows:

```text
ghost-in-the-pipeline/
├── compose.yaml
├── README.md
├── .env.example
├── .gitignore
├── services/
│   ├── gitea/
│   ├── jenkins/
│   ├── registry/
│   ├── worker/
│   ├── staging/
│   ├── production/
│   ├── vault/
│   └── audit/
├── repositories/
│   ├── finance-app/
│   └── nexora-utils/
├── challenges/
├── scripts/
├── tests/
└── docs/
    ├── DEVELOPMENT.md
    ├── WRITEUP.md
    ├── REMEDIATION.md
    └── images/
```

This structure separates infrastructure configuration, application source code, challenge implementation, testing and documentation.

## 4. Docker Network Architecture

Four Docker bridge networks are defined.

| Network | Isolation | Purpose |
|---|---|---|
| frontend | Standard bridge | Host access to selected services |
| development | Internal | Source code management and CI/CD |
| build | Internal | Dependency resolution and build execution |
| production | Internal | Deployment and restricted services |

Internal networks are configured using:

```yaml
internal: true
```

This restricts external connectivity and establishes separate network trust boundaries.

Network segmentation reduces unnecessary communication between services and models enterprise infrastructure isolation.

## 5. Gitea Deployment

### 5.1 Purpose

Gitea provides the company's self-hosted source code management platform.

It will host corporate repositories, developer accounts, service identities, commit histories and repository permissions.

### 5.2 Container Configuration

The following container image was used:

```yaml
image: gitea/gitea:1-rootless
```

The deployed version reported by Gitea is 1.27.3.

The rootless image runs Gitea without requiring root privileges inside the container.

The service also uses:

```yaml
security_opt:
  - no-new-privileges:true
```

This prevents container processes from gaining additional privileges through mechanisms such as setuid executables.

Gitea was deployed using:

```bash
docker compose up -d gitea
```

Container status and startup logs were inspected using:

```bash
docker compose ps
docker compose logs gitea
```

### 5.3 Networking Issue and Resolution

Initially, Gitea was connected exclusively to the internal development network.

Although the container started successfully and listened on port 3000, the web interface was inaccessible from the host.

The container status displayed:

```text
3000/tcp
```

The expected host port mapping was missing.

The issue was resolved by introducing a standard frontend bridge network and connecting Gitea to both networks:

```yaml
networks:
  - frontend
  - development
```

The service port is published on the host loopback interface:

```yaml
ports:
  - "127.0.0.1:3000:3000"
```

The container was recreated using:

```bash
docker compose up -d --force-recreate gitea
```

The Gitea installation interface subsequently became accessible at:

http://localhost:3000

The frontend network introduces potential outbound connectivity. Additional network hardening must be considered before the final release.

### 5.4 Initial Gitea Configuration

Gitea was configured through its initial web installation interface.

| Setting | Value |
|---|---|
| Site title | Nexora Technologies — Git Platform |
| Database | SQLite3 |
| Database path | /var/lib/gitea/data/gitea.db |
| Repository path | /var/lib/gitea/git/repositories |
| Runtime user | git |
| HTTP port | 3000 |
| Base URL | http://localhost:3000/ |
| Administrator | security.admin |

SQLite was selected to minimize infrastructure complexity and resource consumption.

The administrator account is reserved for challenge development and infrastructure management.

### 5.5 Persistent Storage

Gitea requires persistence for both application data and server configuration.

```yaml
volumes:
  - gitea_data:/var/lib/gitea
  - ./services/gitea/config:/etc/gitea
```

The named volume stores application data, including repositories, accounts and the SQLite database.

The bind mount stores Gitea's server configuration independently of the container lifecycle.

The generated configuration was copied from the container using:

```bash
docker compose cp gitea:/etc/gitea ./services/gitea/config
```

The configuration directory is excluded from version control because it may contain sensitive generated values.

```gitignore
services/gitea/config/
```

### 5.6 Persistence Verification

The following commands are used to verify the configuration and database:

```bash
docker compose exec gitea ls -l /etc/gitea/
docker compose exec gitea ls -l /var/lib/gitea/data/
```

Container mounts can be inspected using:

```bash
docker inspect $(docker compose ps -q gitea) \
  --format '{{json .Mounts}}' | python3 -m json.tool
```

Persistence can be tested by removing and recreating the container:

```bash
docker compose down
docker compose up -d gitea
```

The administrator account and server configuration should remain available.

The `-v` option must not be used during this test because it removes the named volumes.

## 6. Development Progress

### Completed

- [x] Docker installation and verification.
- [x] Project directory structure.
- [x] Docker network configuration.
- [x] Gitea container deployment.
- [x] Gitea host connectivity.
- [x] Initial Gitea configuration.
- [x] Persistent storage configuration.

### Pending

- [ ] Complete persistence and administrator authentication tests.
- [ ] Create the Nexora organization.
- [ ] Create corporate users and service identities.
- [ ] Configure teams and repository permissions.
- [ ] Develop the financial application.
- [ ] Create corporate repositories and commit histories.
- [ ] Deploy Jenkins.
- [ ] Deploy the private package registry.
- [ ] Implement the build worker.
- [ ] Implement staging and production environments.
- [ ] Implement secrets management.
- [ ] Implement centralized auditing.
- [ ] Implement CTF challenges and flags.
- [ ] Implement automated provisioning.
- [ ] Pin container image versions.
- [ ] Harden container isolation.
- [ ] Test portability and resource consumption.
- [ ] Complete the challenge write-up.

## 7. Corporate Identity and Access Management

The Nexora organization was created within Gitea to simulate a private corporate software development environment.

### 7.1 Corporate Identities

| Account | Responsibility |
|---|---|
| security.admin | Infrastructure administration |
| alex.dev | Junior developer and CTF player |
| sarah.lead | Lead developer |
| marc.devops | DevOps engineer |
| ci-bot | Automated CI/CD identity |

### 7.2 Repository Structure

Five repositories were created:

- finance-app
- nexora-utils
- pipeline-config
- security-policies
- release-history

Repository permissions are managed through Engineering, DevOps and Compliance teams.

This models role-based access control and separation of duties.

## 8. Financial Application

The finance-app repository contains a Python FastAPI application with health monitoring, version information and invoice calculation functionality.

Unit tests were introduced using Pytest.

The application will serve as the primary workload for the future CI/CD infrastructure.

## 9. Flag 1 — Buried Secrets

### 9.1 Objective

Demonstrate historical information exposure within a Git repository.

### 9.2 Implementation

A fictional diagnostic configuration was committed during the application's development history.

The file was subsequently deleted through a normal Git commit.

Additional legitimate application changes were committed afterward to create a realistic development history.

### 9.3 Technical Explanation

Git retains historical snapshots of committed files.

Removing a sensitive file from the current working tree does not remove its contents from previous commits.

Users with repository read access may therefore recover historical information.

### 9.4 Verification

The challenge is validated using the limited developer account rather than the infrastructure administrator.

Verification includes:

- Repository access permissions.
- Absence of the diagnostic file from the current working tree.
- Availability of historical commits.
- Successful recovery of the synthetic flag.

### 9.5 Educational Objective

The challenge introduces Git forensics, historical information exposure and the importance of preventive secret scanning.

### 9.6 Screenshots

![Corporate organization](images/06-nexora-organization.png)

![Repository permissions](images/07-repository-permissions.png)

![Application commit history](images/08-finance-app-history.png)

![Historical information recovery](images/09-flag1-verification.png)

## Automated Infrastructure Provisioning

### Objective

Ensure that the CTF can be deployed from a fresh repository clone without manual service configuration.

### Implementation

- Pinned Gitea to version 1.27.3-rootless.
- Replaced configuration bind mounts with Docker-managed volumes.
- Automated Gitea configuration through environment variables.
- Implemented administrator and corporate account provisioning.
- Automated organization, repository and team creation through the Gitea REST API.
- Implemented Git bundle restoration to preserve vulnerable repository history.
- Implemented automated deployment verification.
- Implemented a destructive reset mechanism with explicit confirmation.

### Technical Issues Encountered

The initial readiness check failed because Gitea returned HTTP 403 to unauthenticated API requests.

The readiness check was modified to accept HTTP 200 and HTTP 403 for the version endpoint, distinguishing service availability from authorization.

### Validation

An isolated Docker Compose project named `ghost-test` was deployed on port 3001.

Automated verification confirmed successful solver authentication, authorized repository access, restricted repository isolation and recovery of Flag 1 from Git history.

### Technologies and Concepts

Infrastructure as Code, automated provisioning, REST APIs, RBAC, Git bundles, persistent storage, environment isolation and idempotent deployment.

## Milestone 2 — CI/CD Infrastructure

- Dedicated Jenkins build worker configured.
- Private Gitea repository checkout operational.
- Python build environment and pytest configured.
- Automated SCM polling enabled.
- Developer commits automatically trigger CI builds.
- JUnit test results successfully published.
- Build worker isolated through internal Docker networks.
- Linux capabilities dropped and privilege escalation disabled.

Status: Completed.
Next milestone: CI/CD trust boundary challenge (Flag 2).
