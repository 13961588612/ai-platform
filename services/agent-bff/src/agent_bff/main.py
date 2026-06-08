import uvicorn
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from agent_bff.config import settings
from agent_bff.routes import auth, copilotkit, health

app = FastAPI(title="agent-bff", version="0.1.0")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(health.router)
app.include_router(copilotkit.router)
app.include_router(auth.router)


def main() -> None:
    uvicorn.run(
        "agent_bff.main:app",
        host=settings.bff_host,
        port=settings.bff_port,
        reload=settings.app_env == "dev",
    )


if __name__ == "__main__":
    main()
