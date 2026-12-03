
# Flag 02 — Behind the Pipeline

## Scenario

Nexora uses an automated CI/CD infrastructure to test
applications and manage internal software releases.

The development team believes that sensitive internal
services are protected because they are isolated from
the public-facing network.

As a developer, investigate whether this assumption
is correct.

## Starting point

- Gitea account: `alex.dev`
- Access to developer repositories
- Access to Jenkins build results

## Objective

Recover the flag associated with restricted release
information.

## Rules

- Use only the privileges assigned to the developer.
- Do not access the Docker host.
- Do not use administrative credentials.
- Do not modify the underlying infrastructure.

## Flag format

FLAG{...}
