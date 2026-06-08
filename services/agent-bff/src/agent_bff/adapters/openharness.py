from collections.abc import AsyncIterator

import httpx

from agent_bff.config import settings
from agent_bff.context import UserContext


class OpenHarnessClient:
    def __init__(self, base_url: str | None = None) -> None:
        self.base_url = (base_url or settings.openharness_url).rstrip("/")

    async def health(self) -> dict:
        async with httpx.AsyncClient(timeout=10.0) as client:
            response = await client.get(f"{self.base_url}/v1/health")
            response.raise_for_status()
            return response.json()

    async def stream_agent_run(
        self,
        *,
        messages: list[dict],
        skill_id: str | None,
        user_context: UserContext,
    ) -> AsyncIterator[bytes]:
        payload = {
            "messages": messages,
            "skillId": skill_id,
            "userContext": {
                "userId": user_context.user_id,
                "appCode": user_context.app_code,
                "requestId": user_context.request_id,
            },
        }

        async with httpx.AsyncClient(timeout=None) as client:
            async with client.stream(
                "POST",
                f"{self.base_url}/v1/agent/run",
                json=payload,
                headers={"Accept": "text/event-stream"},
            ) as response:
                response.raise_for_status()
                async for chunk in response.aiter_bytes():
                    yield chunk
