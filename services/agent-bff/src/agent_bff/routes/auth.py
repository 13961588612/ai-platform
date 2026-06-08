from fastapi import APIRouter

router = APIRouter(prefix="/api/v1/auth", tags=["auth"])


@router.get("/wework/jsconfig")
async def wework_jsconfig(url: str) -> dict:
    """Phase 4: 返回企微 JS-SDK 签名参数。"""
    return {"status": "not_implemented", "url": url}


@router.post("/wework/login")
async def wework_login() -> dict:
    """Phase 4: code 换平台 JWT。"""
    return {"status": "not_implemented"}


@router.post("/erp/verify")
async def erp_verify() -> dict:
    """Phase 4: 校验 ERP JWT。"""
    return {"status": "not_implemented"}
