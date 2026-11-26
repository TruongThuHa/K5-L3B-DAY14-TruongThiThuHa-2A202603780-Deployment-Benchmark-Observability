"""
Production AI Agent — Part 6 Final Project

Kiểm tra:
    python check_production_ready.py
"""
import json
import logging
import time
from contextlib import asynccontextmanager
from datetime import datetime, timezone

import redis
from fastapi import Depends, FastAPI, Request
from fastapi.responses import JSONResponse
from pydantic import BaseModel, Field

from app.auth import verify_api_key
from app.config import settings
from app.cost_guard import check_budget, record_cost
from app.rate_limiter import check_rate_limit
from app.redis_client import redis_healthy
from utils.mock_llm import ask as llm_ask


# ── Tiêu chí 10: structured logging — mỗi dòng log là 1 JSON object ──
class JsonFormatter(logging.Formatter):
    def format(self, record: logging.LogRecord) -> str:
        entry = {
            "ts": datetime.now(timezone.utc).isoformat(),
            "lvl": record.levelname,
            "event": record.getMessage(),
        }
        entry.update(getattr(record, "extra_fields", {}))
        return json.dumps(entry, ensure_ascii=False)


handler = logging.StreamHandler()
handler.setFormatter(JsonFormatter())
logger = logging.getLogger("agent")
logger.handlers = [handler]
logger.setLevel(logging.INFO)
logger.propagate = False


def log(event: str, **fields) -> None:
    logger.info(event, extra={"extra_fields": fields})


# ── Tiêu chí 11: graceful shutdown ──
# Uvicorn bắt SIGTERM: ngừng nhận request mới, chờ request đang chạy xong rồi mới thoát.
# lifespan chạy phần sau `yield` đúng lúc đó để dọn dẹp và ghi log.
@asynccontextmanager
async def lifespan(app: FastAPI):
    log("startup", environment=settings.environment, port=settings.port)
    yield
    log("shutdown", reason="SIGTERM or stop — in-flight requests finished")


app = FastAPI(title="Production AI Agent", lifespan=lifespan)


class AskRequest(BaseModel):
    question: str = Field(..., min_length=1, max_length=2000)
    user_id: str | None = None


@app.middleware("http")
async def log_requests(request: Request, call_next):
    started = time.perf_counter()
    response = await call_next(request)
    log("request", method=request.method, path=request.url.path,
        status=response.status_code, ms=round((time.perf_counter() - started) * 1000, 1))
    return response


# Redis lỗi giữa chừng → 503 rõ ràng; lỗi khác → 500 không lộ stack trace
@app.exception_handler(redis.RedisError)
async def redis_error_handler(request: Request, exc: redis.RedisError):
    log("redis_error", path=request.url.path, error=type(exc).__name__)
    return JSONResponse(status_code=503, content={"detail": "Service temporarily unavailable"})


@app.exception_handler(Exception)
async def unhandled_error_handler(request: Request, exc: Exception):
    log("unhandled_error", path=request.url.path, error=type(exc).__name__)
    return JSONResponse(status_code=500, content={"detail": "Internal server error"})


# ── Tiêu chí 4: liveness — luôn 200 khi process còn chạy ──
@app.get("/health")
def health():
    return {"status": "ok"}


# ── Tiêu chí 5: readiness — 503 khi không kết nối được Redis ──
@app.get("/ready")
def ready():
    if not redis_healthy():
        return JSONResponse(status_code=503, content={"status": "not ready", "redis": "down"})
    return {"status": "ready", "redis": "ok"}


def _count_tokens(text: str) -> int:
    # Ước lượng thô: ~1 token cho mỗi từ (mock LLM không trả số token thật)
    return max(1, len(text.split()))


@app.post("/ask")
def ask(body: AskRequest, api_key: str = Depends(verify_api_key)):   # tiêu chí 6
    check_rate_limit(api_key)                                         # tiêu chí 7 → 429
    check_budget()                                                    # tiêu chí 8 → 402
    answer = llm_ask(body.question)
    cost = record_cost(_count_tokens(body.question), _count_tokens(answer))
    return {"question": body.question, "answer": answer, "cost_usd": round(cost, 8)}
