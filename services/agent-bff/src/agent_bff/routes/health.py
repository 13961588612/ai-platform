from fastapi import APIRouter

from agent_bff.adapters.openharness import OpenHarnessClient
from agent_bff.config import settings

router = APIRouter(tags=["health"])


@router.get("/api/health")
async def health() -> dict:
    checks: dict[str, str] = {"bff": "ok"}
    try:
        await OpenHarnessClient().health()
        checks["openharness"] = "ok"
    except Exception:
        checks["openharness"] = "error"

    status = "ok" if all(v == "ok" for v in checks.values()) else "degraded"
    return {"status": status, "env": settings.app_env, "checks": checks}


@router.get("/api/health/live")
async def liveness() -> dict:
    return {"status": "ok"}


@router.get("/api/health/ready")
async def readiness() -> dict:
    return await health()
