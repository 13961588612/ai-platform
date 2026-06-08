import uvicorn
from fastapi import FastAPI
from fastapi.responses import StreamingResponse
from pydantic import BaseModel, Field

from openharness_service.agent import run_agent_stream
from openharness_service.config import settings
from openharness_service.skills import list_skills

app = FastAPI(title="openharness-service", version="0.1.0")


class UserContext(BaseModel):
    user_id: str = Field(alias="userId")
    app_code: str = Field(alias="appCode")
    request_id: str | None = Field(default=None, alias="requestId")

    model_config = {"populate_by_name": True}


class AgentRunRequest(BaseModel):
    messages: list[dict] = Field(default_factory=list)
    skill_id: str | None = None
    user_context: UserContext = Field(default_factory=lambda: UserContext(userId="anonymous", appCode="standalone-web"))


@app.get("/v1/health")
async def health() -> dict:
    return {
        "status": "ok",
        "service": "openharness-service",
        "env": settings.app_env,
        "llm_configured": bool(settings.openai_api_key),
    }


@app.get("/v1/skills")
async def skills() -> dict:
    return {"skills": list_skills()}


@app.post("/v1/agent/run")
async def agent_run(body: AgentRunRequest) -> StreamingResponse:
    stream = run_agent_stream(
        messages=body.messages,
        skill_id=body.skill_id,
        user_context=body.user_context.model_dump(by_alias=True),
    )

    return StreamingResponse(
        stream,
        media_type="text/event-stream",
        headers={
            "Cache-Control": "no-cache",
            "Connection": "keep-alive",
            "X-Accel-Buffering": "no",
        },
    )


def main() -> None:
    uvicorn.run(
        "openharness_service.main:app",
        host=settings.openharness_host,
        port=settings.openharness_port,
        reload=settings.app_env == "dev",
    )


if __name__ == "__main__":
    main()
