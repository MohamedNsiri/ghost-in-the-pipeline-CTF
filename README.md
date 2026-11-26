# Ghost in the Pipeline

> An advanced, containerized DevSecOps and software supply chain security CTF.

## Overview

Ghost in the Pipeline is a multi-stage Capture The Flag challenge designed to simulate a corporate software development and deployment infrastructure.

The challenge explores security weaknesses across the software development lifecycle, including source code management, continuous integration, dependency management, artifact verification and production deployment.

The entire infrastructure is designed to run using Docker Compose, providing a reproducible and portable cybersecurity training environment.

## Scenario

Nexora Technologies is a fictional technology company developing an internal financial management application.

The company relies on a self-hosted development platform, automated CI/CD pipelines, private software dependencies and segregated deployment environments.

You have been granted access to the company's infrastructure as a junior developer.

Your objective is to investigate the infrastructure, identify security weaknesses and uncover the hidden flags.

## Challenge Information

| Property | Description |
|---|---|
| Category | DevSecOps / Software Supply Chain Security |
| Difficulty | Advanced |
| Environment | Docker Compose |
| Planned flags | 5 |
| Estimated solving time | 4–8 hours |
| Status | Under development |

## Learning Objectives

- Source code management and repository security.
- Identity and access management in development environments.
- CI/CD pipeline security.
- Software dependency and supply chain security.
- Artifact integrity and provenance.
- Network segmentation and environment isolation.
- Security auditing and incident investigation.

## Infrastructure

The planned infrastructure consists of the following components:

| Component | Technology | Purpose |
|---|---|---|
| Source code management | Gitea | Corporate Git repositories |
| CI/CD | Jenkins | Automated build and release pipelines |
| Package registry | Python package registry | Internal dependencies |
| Build worker | Python / Linux | Build and test execution |
| Staging | FastAPI | Pre-production environment |
| Production | FastAPI | Simulated production environment |
| Secrets management | Custom API | Service credentials and access policies |
| Audit service | Structured JSON logging | Security event collection |

## Requirements

- Docker
- Docker Compose
- Git
- Web browser

## Installation

The project is currently under development. Complete automated provisioning will be available in the final release.

Start the currently implemented Gitea service:

```bash
docker compose up -d gitea
```

Verify the container status:

```bash
docker compose ps
```

Access the Git platform at:

http://localhost:3000

Stop the infrastructure:

```bash
docker compose down
```

## Documentation

- [Development documentation](docs/DEVELOPMENT.md)
- [Challenge write-up — Spoilers](docs/WRITEUP.md)
- [Security remediation](docs/REMEDIATION.md)

## Initial Access

The player starts as a junior developer within Nexora Technologies.

| Property | Value |
|---|---|
| Git platform | http://localhost:3000 |
| Username | `alex.dev` |
| Password | `Nexora-Developer2026!` |
| Organization | `nexora` |

These credentials are fictional and intended exclusively for the local CTF environment.

## Challenge Progress

| Stage | Name | Status |
|---|---|---|
| 1 | Buried Secrets | Implemented |
| 2 | Broken Trust | Under development |
| 3 | The Phantom Dependency | Planned |
| 4 | False Integrity | Planned |
| 5 | Ghost in the Pipeline | Planned |

## Flag Format

All challenge flags follow the format:

`FLAG{...}`

Players are encouraged to investigate the infrastructure independently before consulting the official write-up.

## Disclaimer

This project is intended exclusively for cybersecurity education and authorized security testing.

All organizations, accounts, credentials and financial records used within the challenge are fictional.

The infrastructure must not be exposed to public networks or used as a production environment.
