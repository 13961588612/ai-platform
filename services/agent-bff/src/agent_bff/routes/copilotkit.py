from fastapi import APIRouter, Depends
from fastapi.responses import StreamingResponse
from pydantic import BaseModel, Field

from agent_bff.adapters.openharness import OpenHarnessClient
from agent_bff.context import UserContext, resolve_user_context

router = APIRouter(tags=["copilotkit"])


class CopilotKitRequest(BaseModel):
    thread_id: str | None = Field(default=None, alias="threadId")
    run_id: str | None = Field(default=None, alias="runId")
    messages: list[dict] = Field(default_factory=list)
    agent_id: str | None = Field(default=None, alias="agentId")
    context: dict = Field(default_factory=dict)
    forwarded_props: dict = Field(default_factory=dict, alias="forwardedProps")

    model_config = {"populate_by_name": True}


@router.post("/api/copilotkit")
async def copilotkit_runtime(
    body: CopilotKitRequest,
    user_context: UserContext = Depends(resolve_user_context),
) -> StreamingResponse:
    skill_id = body.forwarded_props.get("skillId") or body.context.get("skillId")
    if body.agent_id == "data-query":
        skill_id = "data-query"

    client = OpenHarnessClient()

    async def event_generator():
        async for chunk in client.stream_agent_run(
            messages=body.messages,
            skill_id=skill_id,
            user_context=user_context,
        ):
            yield chunk

    return StreamingResponse(
        event_generator(),
        media_type="text/event-stream",
        headers={
            "Cache-Control": "no-cache",
            "Connection": "keep-alive",
            "X-Accel-Buffering": "no",
        },
    )
