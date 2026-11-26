# Day 14 Lab - Mission Answers

**Họ tên:** Trương Thị Thu Hà · **Lớp:** K5-L3B
Toàn bộ output bên dưới lấy từ các lệnh đã chạy trên máy (MacBook Air, Apple Silicon, Docker Desktop), lưu nguyên văn trong thư mục `lab14_outputs/`.

---

## Part 1: Localhost vs Production

### Exercise 1.1: Anti-patterns found (`01-localhost-vs-production/develop/app.py`)
1. **Dòng 17–18: secret ghi thẳng trong code** (`OPENAI_API_KEY = "sk-..."`, `DATABASE_URL` có cả mật khẩu `password123`). Đẩy code lên GitHub là lộ key và mật khẩu.
2. **Dòng 34: in secret ra log** (`print(f"[DEBUG] Using key: {OPENAI_API_KEY}")`). Ai đọc được log là lấy được key.
3. **Dòng 21–22: cấu hình cố định trong code** (`DEBUG = True`, `MAX_TOKENS = 500`). Muốn đổi phải sửa code và deploy lại, không tách được cấu hình dev/production.
4. **Dòng 33, 38: dùng `print()` thay cho log có cấu trúc.** Không có mức độ (INFO/ERROR), không có thời gian, máy không lọc/tìm được.
5. **Không có endpoint `/health`** (ghi chú dòng 42). Nền tảng cloud không biết agent còn sống để tự khởi động lại.
6. **Dòng 51–52: `host="localhost"` và `port=8000` cố định.** Trong container/cloud phải nghe `0.0.0.0` và đọc cổng từ biến `PORT` mà Railway/Render cấp.
7. **Dòng 53: `reload=True`** là chế độ phát triển, tốn tài nguyên và không nên bật ở production.
8. **Không xử lý tắt máy (SIGTERM).** Khi nền tảng tắt/thay instance, request đang chạy bị cắt ngang.

### Exercise 1.2: Kết quả gọi bản develop
```
$ curl -X POST "http://localhost:8000/ask?question=Hello"
{"answer":"Agent đang hoạt động tốt! (mock response) Hỏi thêm câu hỏi đi nhé."}
```
Chạy được, nhưng chưa sẵn sàng cho production vì các lỗi ở 1.1.

Bản production (`cp .env.example .env` rồi `python app.py`):
```
$ curl /health
{"status":"ok","uptime_seconds":1.2,"version":"1.0.0","environment":"development","timestamp":"2026-11-26T12:02:39.289479+00:00"}
$ curl /ready
{"ready":true}
$ curl -X POST /ask (JSON)
{"question":"Hello","answer":"Agent đang hoạt động tốt! (mock response) Hỏi thêm câu hỏi đi nhé.","model":"gpt-4o-mini"}
```

### Exercise 1.3: Comparison table
| Feature | Develop | Production | Tại sao quan trọng? |
|---------|---------|------------|---------------------|
| Config | Hardcode trong `app.py` (key, DB URL, DEBUG) | Đọc từ biến môi trường qua `config.py` + file `.env` (không commit) | Không lộ secret khi đẩy code; đổi cấu hình theo môi trường mà không sửa code |
| Health check | Không có | `GET /health` (liveness) và `GET /ready` (readiness) | Nền tảng biết khi nào restart, khi nào tạm ngừng gửi traffic |
| Logging | `print()`, còn in cả secret | Log JSON có cấu trúc, không in secret | Máy tìm/lọc được log, liên kết với trace; không rò rỉ key |
| Shutdown | Đột ngột | Graceful: bắt SIGTERM, xử lý xong request đang chạy rồi mới thoát | Không cắt ngang người dùng khi deploy hoặc scale down |
| Host/Port | `localhost:8000` cố định | `0.0.0.0` + `PORT` từ env | Chạy được trong container và trên cloud |

---

## Part 2: Docker

### Exercise 2.1: Dockerfile questions (`02-docker/develop/Dockerfile`)
1. **Base image:** `python:3.11` (bản Python đầy đủ, rất nặng).
2. **Working directory:** `/app`.
3. **Tại sao COPY requirements.txt trước:** Docker build theo từng lớp (layer) và lưu cache. Thư viện ít thay đổi, code thay đổi liên tục. Copy `requirements.txt` và `pip install` trước thì lần build sau, nếu chỉ sửa code, Docker dùng lại lớp đã cài thư viện, không phải cài lại → build nhanh hơn nhiều.
4. **CMD vs ENTRYPOINT:** `CMD` là lệnh mặc định khi container chạy, có thể bị thay thế khi gõ `docker run <image> <lệnh khác>`. `ENTRYPOINT` là chương trình luôn được chạy; phần gõ thêm sau `docker run` chỉ trở thành tham số của nó.

### Exercise 2.2: Kết quả gọi container
```
$ docker build -f 02-docker/develop/Dockerfile -t my-agent:develop .
$ docker run -p 8000:8000 my-agent:develop
$ curl -X POST "http://localhost:8000/ask?question=What%20is%20Docker"
{"answer":"Container là cách đóng gói app để chạy ở mọi nơi. Build once, run anywhere!"}
```

### Exercise 2.3: Image size comparison
```
$ docker images | grep my-agent
my-agent:advanced              8ac9ef29aea1        265MB         57.5MB
my-agent:develop               b510b71d99b9       1.67GB          415MB
```
(Docker Desktop mới hiện 2 cột: dung lượng trên đĩa và dung lượng nội dung.)
- Develop: **1.67 GB** trên đĩa (415 MB nội dung)
- Production: **265 MB** trên đĩa (57.5 MB nội dung)
- Difference: giảm **≈ 84.5 %** theo dung lượng trên đĩa (≈ 86.2 % theo nội dung)

- **Stage 1 (`builder`):** dùng image có công cụ build để cài thư viện Python.
- **Stage 2 (`runtime`):** bắt đầu lại từ image `slim` sạch, chỉ chép thư viện đã cài và code sang, chạy bằng user không phải root.
- **Vì sao nhỏ hơn:** image cuối không mang theo compiler, cache pip, công cụ build và các gói hệ điều hành của bản `python:3.11` đầy đủ.

### Exercise 2.4: Docker Compose stack (`02-docker/production`)
- **Các service:** `nginx` (cổng 80/443, cửa vào duy nhất), `agent` (FastAPI), `redis` (cache/session), `qdrant` (vector database).
- **Cách nói chuyện:** tất cả nằm chung mạng nội bộ `internal`; gọi nhau bằng tên service (vd `redis://redis:6379/0`, `http://qdrant:6333`). Người dùng chỉ vào được qua Nginx; Nginx chuyển tiếp tới `agent`; `agent` dùng `redis` và `qdrant`. `agent` chỉ khởi động khi `redis` và `qdrant` đã healthy (`depends_on: condition: service_healthy`).

```
người dùng ──► nginx :80 ──► agent :8000 ──┬──► redis :6379
                                           └──► qdrant :6333
```
```
$ docker compose ps
SERVICE   STATUS                             PORTS
agent     Up 25 seconds (health: starting)   8000/tcp
nginx     Up 9 seconds                       0.0.0.0:80->80/tcp, [::]:80->80/tcp, 0.0.0.0:443->443/tcp, [::]:443->443/tcp
qdrant    Up 42 seconds (healthy)            6333-6334/tcp
redis     Up 42 seconds (healthy)            6379/tcp

$ curl http://localhost/health
{"status":"ok","uptime_seconds":6.3,"version":"2.0.0","timestamp":"2026-11-26T12:05:52.717464"}
$ curl -X POST http://localhost/ask
{"answer":"Đây là câu trả lời từ AI agent (mock). Trong production, đây sẽ là response từ OpenAI/Anthropic."}
```

---

## Part 3: Cloud Deployment

### Exercise 3.1: Railway deployment
- URL: **https://agent-production-694f86a4.up.railway.app**
- Screenshot: `screenshots/dashboard.png`, `screenshots/running.png`, `screenshots/test.png`
- Đã deploy chính agent Part 6 (`06-lab-complete/`, Root Directory `/06-lab-complete`) kèm Redis trên Railway, chi tiết trong `DEPLOYMENT.md`.
- 4 lệnh tự kiểm tra CP6 (`lab14_outputs/p3_railway_check.txt`):
```
/health          -> 200
/ready           -> 200
/ask (không key) -> 401
/ask (có key)    -> 200
```
- Ghi chú: Railway đã ngừng cho service mới bật "Config-as-code", nên builder Dockerfile và healthcheck `/health` (giống `railway.toml`) được đặt trong tab Settings của service.

### So sánh `railway.toml` và `render.yaml`
| | `railway.toml` | `render.yaml` |
|---|---|---|
| Định dạng | TOML | YAML (Blueprint) |
| Phạm vi | Cấu hình build + deploy của **một** service | Mô tả **nhiều** service trong một file (vd web + redis) |
| Build | `builder = "NIXPACKS"` tự nhận ngôn ngữ (bài Part 6 dùng `DOCKERFILE`) | `runtime: python` + `buildCommand`, hoặc `runtime: docker` |
| Start / health | `startCommand`, `healthcheckPath`, chính sách restart | `startCommand`, `healthCheckPath`, `plan`, `region`, `autoDeploy` |
| Secret | Đặt ở tab Variables trên dashboard, không nằm trong file | Khai báo tên biến trong file, giá trị dùng `generateValue: true` (Render tự sinh) hoặc `sync: false` (nhập tay trên dashboard) |
| Redis | Thêm Redis bằng dashboard, tham chiếu `${{Redis.REDIS_URL}}` | Khai báo luôn `type: redis` trong cùng file |

Lý do khác nhau: Railway coi mỗi service là một khối cấu hình riêng và để hạ tầng (database, biến) trên dashboard; Render theo kiểu "infrastructure as code", một file mô tả cả hệ thống.

### Exercise 3.3: Pipeline Cloud Run (`cloudbuild.yaml` + `service.yaml`)
1. **test:** chạy `pytest` trong image `python:3.11-slim`; test lỗi thì dừng pipeline.
2. **build:** `docker build` image, gắn 2 tag `ai-agent:$COMMIT_SHA` và `latest`, dùng cache từ bản `latest`.
3. **push:** đẩy image lên Container Registry `gcr.io/$PROJECT_ID`.
4. **deploy:** `gcloud run deploy` lên region `asia-southeast1`, 1–10 instance, 512Mi RAM, 1 CPU, timeout 60s, `ENVIRONMENT=production`, secret `OPENAI_API_KEY` lấy từ Secret Manager.
5. `service.yaml` mô tả cùng service theo kiểu Knative: minScale 1 (tránh cold start), maxScale 10, `containerConcurrency: 80`, giới hạn CPU/RAM, secret từ `secretKeyRef`, `livenessProbe` và `startupProbe` gọi `/health`.

---

## Part 4: API Security

### Exercise 4.1: API key (`04-api-gateway/develop`, chạy `AGENT_API_KEY=secret-key-123 python app.py`)
```
$ curl -i /ask (không có key)
HTTP/1.1 401 Unauthorized
content-type: application/json

{"detail":"Missing API key. Include header: X-API-Key: <your-key>"}

$ curl -i /ask (X-API-Key: secret-key-123)
HTTP/1.1 200 OK
content-type: application/json

{"question":"Hello","answer":"Đây là câu trả lời từ AI agent (mock). Trong production, đây sẽ là response từ OpenAI/Anthropic."}
```
- **Key được check ở đâu:** hàm `verify_api_key` được gắn vào `/ask` bằng `Depends(verify_api_key)`; nó đọc header `X-API-Key` và so với biến môi trường `AGENT_API_KEY`.
- **Sai/thiếu key:** trả `401 Unauthorized`, request không tới được agent.
- **Rotate key:** đổi giá trị `AGENT_API_KEY` trên nền tảng (hoặc `.env`) rồi khởi động lại; không phải sửa code.

### Exercise 4.2: JWT (`04-api-gateway/production`)
```
$ POST /auth/token (student/demo123) -> token: eyJhbGciOiJI...(đã che)
$ curl -i /ask -H "Authorization: Bearer <token>"
HTTP/1.1 200 OK
content-type: application/json
x-content-type-options: nosniff
x-frame-options: DENY

{"question":"Explain JWT","answer":"Đây là câu trả lời từ AI agent (mock). Trong production, đây sẽ là response từ OpenAI/Anthropic.","usage":{"requests_remaining":9,"budget_remaining_usd":2.1e-05}}
```
Luồng JWT: đổi username/password lấy token có chữ ký (hết hạn sau 60 phút, chứa username và role) → gửi token trong header `Authorization: Bearer ...` → server kiểm chữ ký, không cần tra database.

### Exercise 4.3: Rate limiting
```
Request 1 -> 200
Request 2 -> 200
Request 3 -> 200
Request 4 -> 200
Request 5 -> 200
Request 6 -> 200
Request 7 -> 200
Request 8 -> 200
Request 9 -> 200
Request 10 -> 429
Request 11 -> 429
Request 12 -> 429
Request 13 -> 429
Request 14 -> 429
Request 15 -> 429

$ curl -i (sau khi vượt giới hạn)
HTTP/1.1 429 Too Many Requests
x-ratelimit-limit: 10
x-ratelimit-remaining: 0
retry-after: 59

{"detail":{"error":"Rate limit exceeded","limit":10,"window_seconds":60,"retry_after_seconds":59}}
```
(Request đầu tiên ở 4.2 đã dùng 1 lượt, nên trong vòng lặp lượt thứ 10 bị chặn.)
- **Thuật toán:** sliding window: mỗi user giữ danh sách thời điểm request trong 60 giây gần nhất, bỏ các mốc cũ hơn 60 giây rồi đếm.
- **Giới hạn:** user thường (`student`) 10 request/phút; admin (`teacher`) 100 request/phút.
- **Bypass cho admin:** không tắt giới hạn mà dùng bộ giới hạn riêng `rate_limiter_admin` với ngưỡng cao hơn, chọn theo `role` trong JWT.

### Exercise 4.4: Cost guard implementation
- **Trước khi gọi LLM:** đọc số tiền đã tiêu của user trong kỳ (ngày/tháng). Nếu cộng chi phí ước tính mà vượt ngân sách thì từ chối bằng `402 Payment Required`; còn có bộ đếm tổng toàn hệ thống để chặn khi cả hệ thống vượt ngân sách ngày.
- **Sau khi gọi LLM:** tính chi phí thật theo số token input/output × đơn giá, cộng vào sổ.
- **Lưu ở đâu:** bản production thật nên để sổ này trong **Redis** (vd key `budget:<user_id>:<YYYY-MM>` dùng `INCRBYFLOAT`, `EXPIRE` ~32 ngày) để nhiều instance dùng chung, không mất khi restart, và tự reset khi sang tháng mới vì tên key đổi.
- Rate limit bảo vệ **tốc độ** (chống spam), cost guard bảo vệ **tiền** (một user gửi ít nhưng câu dài vẫn có thể đốt tiền), nên cần cả hai. Agent Part 6 của mình làm cost guard bằng Redis theo cách này (`06-lab-complete/app/cost_guard.py`).

---

## Part 5: Scaling & Reliability

### Exercise 5.1–5.2: Health check và graceful shutdown (`05-scaling-reliability/develop`)
```
$ curl /health
{"status":"ok","uptime_seconds":2.6,"version":"1.0.0","environment":"development","timestamp":"2026-11-26T12:06:26.198559+00:00","checks":{"memory":{"status":"ok","used_percent":85.7}}}
$ curl /ready
{"ready":true,"in_flight_requests":1}
```
- **`/health` (liveness)** trả lời "process còn sống không?". Không trả lời → nền tảng **restart** container.
- **`/ready` (readiness)** trả lời "đã sẵn sàng nhận traffic chưa?" (đã load xong, kết nối được Redis/DB...). Trả 503 → load balancer **tạm ngừng gửi traffic** tới instance đó nhưng **không restart**.

Test graceful shutdown: gửi 1 request rồi gửi `SIGTERM` ngay lập tức:
```
Response của request đang chạy khi gửi SIGTERM:
{"answer":"Tôi là AI agent được deploy lên cloud. Câu hỏi của bạn đã được nhận."}

INFO:     Shutting down
INFO:     127.0.0.1:51210 - "POST /ask?question=Long%20task HTTP/1.1" 200 OK
INFO:     Waiting for application shutdown.
2026-11-26 19:06:32,763 INFO 🔄 Graceful shutdown initiated...
2026-11-26 19:06:32,764 INFO ✅ Shutdown complete
INFO:     Application shutdown complete.
```
Request đang chạy vẫn hoàn thành (200) dù server đã nhận lệnh tắt; server ngừng nhận request mới, xử lý xong rồi mới thoát.

### Exercise 5.3–5.5: Stateless, load balancing, `test_stateless.py`
`docker compose -p k5-day14-scaling up -d --build --scale agent=3`, rồi `python test_stateless.py`:
```
NAME                       STATUS
k5-day14-scaling-agent-1   Up 13 seconds (healthy)
k5-day14-scaling-agent-2   Up 12 seconds (healthy)
k5-day14-scaling-agent-3   Up 12 seconds (healthy)
k5-day14-scaling-nginx-1   Up 11 seconds
k5-day14-scaling-redis-1   Up 24 seconds (healthy)

Session ID: 6cb79e11-8813-4b36-9535-5543dbaeb2e7
Request 1: [instance-5d1f0c]
Request 2: [instance-e27a54]
Request 3: [instance-5d1f0c]
Request 4: [instance-c8c9af]
Request 5: [instance-e27a54]
Total requests: 5
Instances used: {'instance-e27a54', 'instance-5d1f0c', 'instance-c8c9af'}
✅ All requests served despite different instances!
--- Conversation History ---
Total messages: 10
✅ Session history preserved across all instances via Redis!
```
- 5 câu của cùng một cuộc trò chuyện được Nginx chia cho cả 3 instance, nhưng lịch sử vẫn đủ 10 tin nhắn.
- Lý do: lịch sử (state) nằm trong **Redis** dùng chung, không nằm trong RAM của từng instance. Nếu để trong RAM, instance B không biết câu hỏi trước đó gửi tới instance A, và tắt instance nào là mất dữ liệu của instance đó.
- Nginx đóng vai load balancer, phân phối request giữa các instance; một instance chết thì `proxy_next_upstream` chuyển sang instance khác.

---

## Part 6: Output `check_production_ready.py` (phần "📋 Checklist Deliverable")
Chạy `python check_production_ready.py` (bản đầy đủ, có Docker) trong `06-lab-complete/`, output đầy đủ ở `lab14_outputs/p6_check_production_ready.txt`:
```
  📋 Checklist Deliverable
     ✅ Dockerfile (multi-stage, < 500 MB)
     ✅ docker-compose.yml (agent + redis)
     ✅ .dockerignore
     ✅ Health check endpoint (GET /health)
     ✅ Readiness endpoint (GET /ready)
     ✅ API Key authentication
     ✅ Rate limiting
     ✅ Cost guard
     ✅ Config từ environment variables
     ✅ Structured logging
     ✅ Graceful shutdown
     ✅ Public URL ready (Railway / Render config)
----------------------------------------------------------------
  Result: 12/12 tiêu chí đạt · 41/41 checks passed
  🎉 PASS 12/12 — PRODUCTION READY! Deploy nào!
```

---

## AI log
| Lần | Hỏi AI gì | Nhận được gì | Mình tự sửa / tự kiểm tra thế nào |
|---|---|---|---|
| 1 | Nhờ Claude giải thích slide Day 14 và repo lab cho người không chuyên kỹ thuật, vẽ sơ đồ | Bài giải thích, sơ đồ draw.io quy trình lab và kiến trúc hệ thống, file hướng dẫn từng bước | Đọc lại, đối chiếu với `CODE_LAB.md`, `RUBRIC.md` |
| 2 | Nhờ Claude viết code các chỗ TODO Part 6 (`app/*.py`, Dockerfile, compose, `.dockerignore`, `.env.example`, `railway.toml`) | Code hoàn chỉnh kèm phần giải thích từng file | Chạy `check_production_ready.py` trên máy mình; lần đầu lỗi `Permission denied` trong container (file chỉ có quyền đọc cho chủ) → sửa Dockerfile thêm `COPY --chown`, chạy lại |
| 3 | Nhờ Claude viết các script tự động `lab14_auto/`, cho Claude truy cập thư mục repo để ghi file, đọc kết quả, và thao tác trên Railway (tạo project, Redis, biến môi trường, domain) qua trình duyệt | Script chạy Part 1–7 và lưu output vào `lab14_outputs/`; Claude đọc output thật để soạn `MISSION_ANSWERS.md`, `BENCHMARK_REPORT.md` | Mình tự chạy các script trên máy mình; mọi con số lấy từ file JSON/CSV/log trong repo, không ước lượng |
| 4 | Nhờ Claude gợi ý cách sửa `KNOWLEDGE_BASE` cho 2 câu eval sai | Thêm 2 tài liệu (HPA, JWT) theo đúng `missing_keywords` | Chạy lại eval: 23/23, không regression, exit code 0 |
| 5 | Nhờ Claude chạy Part 7 production (stack Prometheus/Grafana/Jaeger, Locust, chaos A–E): Claude viết `lab14_auto/cp8.sh`, chụp Grafana/Jaeger/Prometheus bằng trình duyệt, tìm trace chậm và trace lỗi qua API Jaeger | 4 ảnh Part 7, bảng chaos, trace + log cùng `trace_id`, bảng scaling, phát hiện lỗi `PYTHONUSERBASE` trong Dockerfile production của repo | Mình tự chạy script và lệnh `grep_trace_logs.sh` trên máy; đối chiếu số trong report với `lab14_outputs/p7_*`, `benchmark-results/*.csv` |
