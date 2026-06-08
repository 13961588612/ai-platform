import json
from collections.abc import AsyncIterator

from openharness_service.config import settings
from openharness_service.skills import load_skill


async def run_agent_stream(
    *,
    messages: list[dict],
    skill_id: str | None,
    user_context: dict,
) -> AsyncIterator[str]:
    """Phase 0 placeholder stream. Phase 1+ will call openharness-ai + MCP."""
    last_user = next((m.get("content", "") for m in reversed(messages) if m.get("role") == "user"), "")
    skill_hint = ""
    if skill_id:
        content = load_skill(skill_id)
        if content:
            skill_hint = f" [skill={skill_id}]"

    app_code = user_context.get("appCode", "unknown")
    user_id = user_context.get("userId", "anonymous")

    reply = (
        f"（Phase 0 占位回复{skill_hint}）\n"
        f"- 用户: {user_id}\n"
        f"- 来源: {app_code}\n"
        f"- 模型: {settings.openai_model}\n\n"
        f"收到: {last_user}"
    )

    yield _sse("RUN_STARTED", {"runId": "run_placeholder"})
    yield _sse("TEXT_MESSAGE_START", {"messageId": "msg_1"})
    for chunk in _chunk_text(reply):
        yield _sse("TEXT_MESSAGE_CONTENT", {"messageId": "msg_1", "content": chunk})
    yield _sse("TEXT_MESSAGE_END", {"messageId": "msg_1"})
    yield _sse("RUN_FINISHED", {"runId": "run_placeholder"})


def _chunk_text(text: str, size: int = 24) -> list[str]:
    return [text[i : i + size] for i in range(0, len(text), size)]


def _sse(event: str, data: dict) -> str:
    return f"event: {event}\ndata: {json.dumps(data, ensure_ascii=False)}\n\n"
