"""
Rate limiting (tiêu chí 7).

  • Mỗi API key tối đa RATE_LIMIT_PER_MINUTE request trong 60 giây (sliding window)
  • Vượt giới hạn → HTTP 429 kèm header Retry-After
  • State lưu trong Redis → mọi worker / instance dùng chung, còn nguyên sau khi restart
"""
import hashlib
import time
import uuid

from fastapi import HTTPException

from app.config import settings
from app.redis_client import r

WINDOW_SECONDS = 60


def check_rate_limit(key: str) -> None:
    # Băm key để không lưu API key thật trong Redis
    bucket = "ratelimit:" + hashlib.sha256(key.encode()).hexdigest()[:16]
    now = time.time()

    pipe = r.pipeline()
    pipe.zremrangebyscore(bucket, 0, now - WINDOW_SECONDS)  # bỏ request cũ hơn 60 giây
    pipe.zcard(bucket)                                       # đếm request còn trong cửa sổ
    _, count = pipe.execute()

    if count >= settings.rate_limit_per_minute:
        oldest = r.zrange(bucket, 0, 0, withscores=True)
        retry_after = int(WINDOW_SECONDS - (now - oldest[0][1])) + 1 if oldest else WINDOW_SECONDS
        raise HTTPException(
            status_code=429,
            detail="Rate limit exceeded",
            headers={"Retry-After": str(max(retry_after, 1))},
        )

    pipe = r.pipeline()
    pipe.zadd(bucket, {f"{now}-{uuid.uuid4().hex}": now})
    pipe.expire(bucket, WINDOW_SECONDS)
    pipe.execute()
