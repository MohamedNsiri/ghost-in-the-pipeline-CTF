from fastapi import FastAPI, HTTPException

app = FastAPI(
    title="Nexora Release Validator",
    version="1.0.0"
)

RELEASES = {
    "finance-app": {
        "version": "1.4.2",
        "status": "approved",
        "channel": "development"
    },
    "nexora-utils": {
        "version": "2.1.0",
        "status": "pending",
        "channel": "internal"
    }
}


@app.get("/health")
def health():
    return {"status": "healthy"}


@app.get("/api/v1/releases")
def releases():
    return RELEASES


@app.get("/api/v1/releases/{project}")
def release(project: str):
    if project not in RELEASES:
        raise HTTPException(
            status_code=404,
            detail="Unknown project"
        )

    return RELEASES[project]

INTERNAL_RELEASES = {
    "finance-app": {
        "release_id": "NX-FIN-142",
        "approved": True,
        "classification": "internal"
    },
    "nexora-utils": {
        "release_id": "NX-UTIL-210",
        "approved": False,
        "classification": "restricted",
        "registry": "http://registry:8080",
        "package": "nexora-utils",
        "audit_reference": "FLAG{n3tw0rk_trust_1s_n0t_auth}"
    }
}


@app.get("/api/v1/internal/releases/{project}")
def internal_release(project: str):
    if project not in INTERNAL_RELEASES:
        raise HTTPException(
            status_code=404,
            detail="Unknown project"
        )

    return INTERNAL_RELEASES[project]
