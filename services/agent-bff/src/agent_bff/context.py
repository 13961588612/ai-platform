from dataclasses import dataclass

from fastapi import Header, HTTPException, Request

from agent_bff.config import VALID_APP_CODES, settings


@dataclass(frozen=True)
class UserContext:
    user_id: str
    app_code: str
    request_id: str | None


def resolve_user_context(
    request: Request,
    x_user_id: str | None = Header(default=None, alias="X-USER-ID"),
    x_app_code: str | None = Header(default=None, alias="X-APP-CODE"),
    x_request_id: str | None = Header(default=None, alias="X-Request-Id"),
) -> UserContext:
    if settings.auth_mode == "mock" and settings.app_env == "dev":
        user_id = x_user_id or request.headers.get("x-mock-user-id") or "dev-user-001"
        app_code = x_app_code or request.headers.get("x-mock-app-code") or "standalone-web"
    else:
        if not x_user_id:
            raise HTTPException(status_code=401, detail="Missing X-USER-ID")
        if not x_app_code:
            raise HTTPException(status_code=401, detail="Missing X-APP-CODE")
        user_id = x_user_id
        app_code = x_app_code

    if app_code not in VALID_APP_CODES:
        raise HTTPException(status_code=400, detail=f"Invalid X-APP-CODE: {app_code}")

    return UserContext(
        user_id=user_id,
        app_code=app_code,
        request_id=x_request_id or request.headers.get("X-Request-Id"),
    )
