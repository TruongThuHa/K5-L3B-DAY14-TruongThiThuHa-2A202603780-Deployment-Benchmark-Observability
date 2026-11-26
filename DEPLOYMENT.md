# Deployment Information

## Public URL
https://agent-production-694f86a4.up.railway.app

## Platform
Railway (project `sweet-commitment`, environment `production`, region US East)

| Service | Nguồn | Ghi chú |
|---|---|---|
| `agent` | GitHub repo này, nhánh `main`, **Root Directory `/06-lab-complete`** | Build bằng `Dockerfile` (multi-stage), healthcheck `/health`, tự deploy lại khi push lên `main` |
| `Redis` | Railway Redis | Agent đọc qua biến `REDIS_URL` (mạng nội bộ Railway) |

Cấu hình build/deploy (`builder = DOCKERFILE`, `healthcheckPath = /health`) giống `06-lab-complete/railway.toml`. Railway hiện ngừng cho service mới bật "Config-as-code", nên các giá trị này được đặt trong tab Settings của service (Builder: Dockerfile, Healthcheck Path: `/health`).

## Test Commands

```bash
BASE="https://agent-production-694f86a4.up.railway.app"
curl -sS -o /dev/null -w '%{http_code}\n' "$BASE/health"   # 200
curl -sS -o /dev/null -w '%{http_code}\n' "$BASE/ready"    # 200
curl -sS -o /dev/null -w '%{http_code}\n' -X POST "$BASE/ask" -H 'Content-Type: application/json' -d '{"question":"Hello"}'   # 401
curl -sS -o /dev/null -w '%{http_code}\n' -X POST "$BASE/ask" -H 'Content-Type: application/json' -H "X-API-Key: $AGENT_API_KEY" -d '{"question":"Hello"}'   # 200
```

Kết quả đã chạy (`lab14_outputs/p3_railway_check.txt`):
```
/health          -> 200
/ready           -> 200
/ask (không key) -> 401
/ask (có key)    -> 200
```

Kiểm tra bằng script chấm (`lab14_outputs/p3_public_url_check.txt`):
```
✅ Public URL: GET https://agent-production-694f86a4.up.railway.app/health → 200
```

### API Test (with authentication)
```bash
curl -X POST https://agent-production-694f86a4.up.railway.app/ask \
  -H "X-API-Key: $AGENT_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{"user_id": "test", "question": "What is deployment?"}'
# {"question":"What is deployment?","answer":"Deployment là quá trình đưa code từ máy bạn lên server để người khác dùng được.","cost_usd":1.005e-05}
```

## Environment Variables Set (tab Variables trên Railway, không ghi trong code)
- `AGENT_API_KEY` (chuỗi ngẫu nhiên, không commit)
- `REDIS_URL` = `${{Redis.REDIS_URL}}` (tham chiếu Redis của Railway)
- `ENVIRONMENT` = `production`
- `RATE_LIMIT_PER_MINUTE` = `10`
- `DAILY_BUDGET_USD` = `1.0`
- `PORT` (Railway tự cấp, Dockerfile đọc `${PORT:-8000}`)

## Screenshots
- [Deployment dashboard](screenshots/dashboard.png) — project gồm `agent` + `Redis`, cả hai Online
- [Service running](screenshots/running.png) — deployment ACTIVE, "Deployment successful"
- [Test results](screenshots/test.png) — 4 lệnh kiểm tra trả 200 / 200 / 401 / 200
