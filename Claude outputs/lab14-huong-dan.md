# Lab 14 (Day 14) — Hướng dẫn từng bước trên Mac, làm trong VS Code

Repo đề: https://github.com/VinUni-AI20k/K5-L3-Day14-Deployment-Agent-Benchmark-Observability
Bài **cá nhân**. Tổng 120 điểm thô, quy về thang 100, **đạt từ 70/100**. Part 6 chiếm 60/120 điểm, nên đừng để CP1–CP4 ăn hết giờ.

---

## Cách đọc hướng dẫn này

- **"Dán lệnh"** nghĩa là: bấm chuột vào khung Terminal ở dưới cùng VS Code → bấm **Cmd + V** → bấm **Enter**.
- Mỗi khối lệnh xám là để **copy nguyên khối**: rê chuột vào khối → bấm nút copy ở góc phải (hoặc bôi đen rồi Cmd + C).
- Dòng bắt đầu bằng `#` trong khối lệnh là lời giải thích, dán vào cũng không sao.
- 🟢 = kết quả mong đợi. ⚠️ = chỗ hay sai. 📝 = ghi vào bài nộp.
- **Không bao giờ** dán API key, token, mật khẩu vào file sẽ đẩy lên GitHub.

### Repo này gồm những gì

| Thư mục / file | Là gì | Bạn làm gì với nó |
|---|---|---|
| `01-localhost-vs-production/` | Bài tập 1: bản viết ẩu (`develop`) và bản chuẩn (`production`) | Chạy thử, so sánh, trả lời câu hỏi |
| `02-docker/` | Bài tập 2: Dockerfile đơn giản và Dockerfile nhiều giai đoạn | Build, đo MB, trả lời câu hỏi |
| `03-cloud-deployment/` | Mẫu deploy Railway / Render / Cloud Run | Chỉ đọc 2 file Cloud Run (Exercise 3.3) |
| `04-api-gateway/` | Bài tập 4: API key, JWT, rate limit, cost guard | Chạy thử, lấy mã 401/200/429 |
| `05-scaling-reliability/` | Bài tập 5: health check, tắt máy lịch sự, chạy 3 bản + Redis | Chạy thử, giải thích |
| `06-lab-complete/` | **Part 6 — bài chính**: bản khung có chỗ `TODO` | Điền code tới khi script chấm báo `PASS 12/12`, rồi deploy |
| `06-lab-complete/benchmark-observability/` | **Part 7**: đo tốc độ, chấm chất lượng, Grafana, Jaeger, alert | Chạy, lấy số, chụp ảnh, điền báo cáo |
| `CODE_LAB.md` | Đề chi tiết từng bài tập | Đọc khi cần biết câu hỏi gốc |
| `CHECKPOINTS.md`, `RUBRIC.md`, `SUBMISSION.md`, `RULES.md` | Lịch làm, cách chấm, cách nộp, luật | Đã tóm vào hướng dẫn này |
| `utils/mock_llm.py` | AI giả, không tốn tiền, không cần key | Không phải sửa |

### Luật quan trọng (RULES.md)

1. Được dùng AI, nhưng **mỗi lần dùng AI cho code Part 6 hoặc câu trả lời phải ghi vào mục "AI log" cuối `MISSION_ANSWERS.md`**: hỏi gì, nhận gì, tự sửa và tự kiểm tra thế nào. Hướng dẫn này là một lần dùng AI, nhớ ghi.
2. Lab Coach có thể hỏi bạn giải thích bất kỳ dòng code nào trong `06-lab-complete/app/`. Vì vậy mỗi file code bên dưới đều có phần "đọc hiểu", hãy đọc.
3. **Mọi con số** (MB, ms, %, thời gian alert) phải lấy từ lệnh bạn tự chạy. Không chép số trong README hay trong hướng dẫn này.
4. Không sửa `check_production_ready.py` và `golden_dataset.jsonl`.
5. Không commit file `.env` (bị trừ 10 điểm). Không ghi email, số điện thoại vào bài.

---

## PHẦN 0 — Cài app (làm một lần, trước buổi lab)

### 0.1 VS Code
1. Mở Safari → vào https://code.visualstudio.com → bấm nút xanh **Download for macOS**.
2. Mở thư mục **Downloads** trong Finder → kéo **Visual Studio Code.app** vào thư mục **Applications**.
3. Mở VS Code từ Launchpad. Nếu Mac hỏi "app tải từ internet, có mở không?" → bấm **Open**.

### 0.2 Mở Terminal trong VS Code
- Menu trên cùng: **Terminal → New Terminal** (hoặc bấm **Ctrl + `**, phím ` nằm dưới phím Esc).
- Khung đen/trắng hiện ở dưới cùng là Terminal. Từ giờ mọi lệnh đều dán vào đây.
- Muốn có **Terminal thứ 2** (để vừa chạy server vừa gửi lệnh): bấm dấu **+** ở góc phải khung Terminal. Đổi qua lại bằng danh sách bên phải khung Terminal.

### 0.3 Git
Dán lệnh:
```bash
git --version
```
- 🟢 Hiện `git version 2.x` → xong.
- Nếu Mac hiện cửa sổ "The git command requires the command line developer tools" → bấm **Install** → **Agree** → chờ 5–10 phút → chạy lại lệnh trên.

### 0.4 Python 3.11
1. Vào https://www.python.org/downloads/macos/ → tìm dòng **Python 3.11.x** (bản mới nhất của 3.11) → bấm **Download macOS 64-bit universal2 installer**.
2. Mở file `.pkg` vừa tải → bấm **Continue** liên tục → **Agree** → **Install** → nhập mật khẩu máy Mac.
3. Khi cài xong, Finder tự mở thư mục Python 3.11 → bấm đúp **Install Certificates.command** (cửa sổ Terminal tự chạy rồi xong, đóng lại).
4. Quay lại VS Code, **đóng Terminal cũ** (bấm biểu tượng thùng rác ở khung Terminal) rồi mở Terminal mới, dán:
```bash
python3.11 --version
```
🟢 Hiện `Python 3.11.x`.

### 0.5 Docker Desktop
1. Bấm logo  góc trái màn hình → **About This Mac** → xem dòng **Chip**: "Apple M…" là chip Apple, "Intel" là chip Intel.
2. Vào https://www.docker.com/products/docker-desktop/ → **Download for Mac** → chọn đúng loại chip.
3. Mở file `.dmg` → kéo **Docker** vào **Applications** → mở Docker từ Launchpad → bấm **Accept** → chọn **Use recommended settings** → nhập mật khẩu Mac. Bỏ qua bước đăng nhập (bấm **Skip** / **Continue without signing in**).
4. Chờ tới khi biểu tượng con cá voi trên thanh menu (góc phải trên) đứng yên, hoặc cửa sổ Docker ghi **Engine running**.
5. Mở Terminal VS Code mới, dán:
```bash
docker run --rm hello-world
docker compose version
```
🟢 Thấy dòng `Hello from Docker!` và `Docker Compose version v2…`.

⚠️ **Mỗi lần làm bài có dùng Docker, phải mở app Docker Desktop trước.** Lỗi "Cannot connect to the Docker daemon" nghĩa là chưa mở Docker Desktop.

---

## PHẦN 1 — CP0: Fork, đổi tên repo, clone về máy (10 phút)

### 1.1 Fork repo về GitHub của bạn
1. Đăng nhập https://github.com bằng tài khoản **TruongThuHa**.
2. Mở https://github.com/VinUni-AI20k/K5-L3-Day14-Deployment-Agent-Benchmark-Observability
3. Bấm nút **Fork** (góc phải trên, cạnh nút Star) → trang "Create a new fork" hiện ra → để nguyên → bấm nút xanh **Create fork**.

### 1.2 Đổi tên repo đúng mẫu
1. Trong repo vừa fork (địa chỉ có dạng `github.com/TruongThuHa/...`), bấm tab **Settings** (hình bánh răng, hàng tab trên cùng).
2. Ô **Repository name** → xoá tên cũ → dán:
```text
K5-L3B-DAY14-TruongThiThuHa-2A202603780-Deployment-Benchmark-Observability
```
3. Bấm **Rename**.
4. Kiểm tra repo đang **Public**: kéo xuống cuối trang Settings, mục "Danger Zone" ghi "This repository is currently public". Nếu đang private thì bấm **Change visibility** → **Make public**.

⚠️ Sai tên repo bị trừ 5 điểm. Họ tên viết liền, không dấu, viết hoa chữ cái đầu.

### 1.3 Clone về máy
1. Trên trang repo của bạn, bấm nút xanh **<> Code** → tab **HTTPS** → bấm biểu tượng copy cạnh địa chỉ.
2. Trong Terminal VS Code, dán (đổi phần cuối nếu địa chỉ của bạn khác):
```bash
cd ~/Documents
git clone https://github.com/TruongThuHa/K5-L3B-DAY14-TruongThiThuHa-2A202603780-Deployment-Benchmark-Observability.git
```
3. Trong VS Code: menu **File → Open Folder…** → bấm **Documents** ở cột trái → chọn thư mục `K5-L3B-DAY14-TruongThiThuHa-...` → bấm **Open**.
4. Nếu VS Code hỏi "Do you trust the authors of the files in this folder?" → bấm **Yes, I trust the authors**.
5. Mở Terminal mới (**Terminal → New Terminal**). Terminal giờ tự đứng ở thư mục repo, gọi là **gốc repo**.

### 1.4 Khai báo tên và email cho git (để commit được tính cho bạn)
```bash
git config user.name "TruongThuHa"
git config user.email "thuha261102@gmail.com"
```

### 1.5 Tạo môi trường Python riêng cho bài
```bash
python3.11 -m venv .venv
source .venv/bin/activate
python --version
```
- 🟢 Đầu dòng Terminal có chữ `(.venv)` và hiện `Python 3.11.x`.
- Nếu VS Code hiện thông báo góc phải dưới "We noticed a new environment has been created. Do you want to select it for the workspace folder?" → bấm **Yes**.
- ⚠️ **Mỗi lần mở Terminal mới**, nếu không thấy `(.venv)` ở đầu dòng thì phải đứng ở gốc repo và dán lại `source .venv/bin/activate`.
- Thư mục `.venv` đã nằm trong `.gitignore`, sẽ không bị đẩy lên GitHub.

### 1.6 Tạo sẵn 3 file nộp bài + thư mục ảnh
```bash
mkdir -p screenshots reports benchmark-results
cp -n 06-lab-complete/benchmark-observability/BENCHMARK_REPORT_TEMPLATE.md BENCHMARK_REPORT.md
touch MISSION_ANSWERS.md DEPLOYMENT.md
```
Mở `MISSION_ANSWERS.md` (cột Explorer bên trái VS Code → bấm đúp tên file) → dán khung dưới đây → **Cmd + S** để lưu:

```markdown
# Day 14 Lab - Mission Answers

## Part 1: Localhost vs Production
### Exercise 1.1: Anti-patterns found
1.
2.
3.
4.
5.

### Exercise 1.2: Kết quả gọi bản develop
```

```

### Exercise 1.3: Comparison table
| Feature | Develop | Production | Tại sao quan trọng? |
|---------|---------|------------|---------------------|
| Config | | | |
| Health check | | | |
| Logging | | | |
| Shutdown | | | |

## Part 2: Docker
### Exercise 2.1: Dockerfile questions
1. Base image:
2. Working directory:
3. Tại sao COPY requirements.txt trước:
4. CMD vs ENTRYPOINT:

### Exercise 2.2: Kết quả gọi container
```

```

### Exercise 2.3: Image size comparison
- Develop: ___ MB
- Production: ___ MB
- Difference: ___ %
- Stage 1 làm gì / Stage 2 làm gì / vì sao nhỏ hơn:

### Exercise 2.4: Docker Compose stack
- Các service:
- Chúng nói chuyện với nhau thế nào:
- Kết quả test qua Nginx:
```

```

## Part 3: Cloud Deployment
### Exercise 3.1: Railway deployment
- URL:
- Screenshot: screenshots/dashboard.png, screenshots/running.png, screenshots/test.png

### So sánh railway.toml và render.yaml

### Exercise 3.3: Pipeline Cloud Run (3–5 dòng)

## Part 4: API Security
### Exercise 4.1: API key
```

```
### Exercise 4.2: JWT
```

```
### Exercise 4.3: Rate limiting (thấy 429)
```

```
### Exercise 4.4: Cost guard implementation

## Part 5: Scaling & Reliability
### Exercise 5.1–5.2: Health check và graceful shutdown

### Exercise 5.3–5.5: Stateless, load balancing, test_stateless.py
```

```

## Part 6: Output check_production_ready.py (phần "📋 Checklist Deliverable")
```

```

## AI log
| Lần | Hỏi AI gì | Nhận được gì | Mình tự sửa / tự kiểm tra thế nào |
|---|---|---|---|
| 1 | | | |
```

⚠️ Trong file `.md`, mỗi khối có 3 dấu ``` mở và 3 dấu ``` đóng. Dán output lệnh vào **giữa** hai dòng đó.

---

## PHẦN 2 — CP1: Part 1 · Localhost vs Production (20 phút)

### Bước 1. Chạy bản ẩu (develop)
Terminal 1 (đứng ở gốc repo, có `(.venv)`):
```bash
cd 01-localhost-vs-production/develop
pip install -r requirements.txt
python app.py
```
🟢 Thấy `Uvicorn running on http://localhost:8000`. Để nguyên Terminal này chạy.

Bấm **+** mở Terminal 2, dán:
```bash
curl -X POST "http://localhost:8000/ask?question=Hello"
```
🟢 Nhận về một dòng `{"answer": "..."}`. 📝 Dán dòng này vào mục **Exercise 1.2**.

⚠️ Bản develop nhận câu hỏi qua địa chỉ (`?question=`), **không** nhận JSON. Gửi JSON sẽ bị lỗi 422.

Quay lại Terminal 1 → bấm **Ctrl + C** để tắt server.

### Bước 2. Đọc code tìm lỗi (Exercise 1.1)
Trong Explorer, mở `01-localhost-vs-production/develop/app.py`. Các dòng có ký hiệu ❌ là gợi ý. 📝 Tự viết **ít nhất 5 lỗi bằng lời của bạn, kèm số dòng**, ví dụ dạng: "Dòng 17: API key ghi thẳng trong code → đẩy lên GitHub là lộ key".

Gợi ý những thứ cần tìm: secret hardcode, log in ra cả secret, không có `/health`, port cố định, `host="localhost"`, bật `reload`/debug, dùng `print` thay vì log có cấu trúc, không xử lý tắt máy.

### Bước 3. Chạy bản chuẩn (production) và so sánh (Exercise 1.3)
Terminal 1:
```bash
cd ../production
cp .env.example .env
pip install -r requirements.txt
python app.py
```
Terminal 2:
```bash
curl http://localhost:8000/health
curl http://localhost:8000/ready
```
🟢 Cả hai trả JSON có chữ `ok`/`ready`.

Mở `01-localhost-vs-production/production/app.py` và `config.py`, đặt cạnh file develop (chuột phải lên tab → **Split Right**). 📝 Điền bảng so sánh: Config (hardcode ↔ đọc biến môi trường), Health check (không có ↔ có `/health`, `/ready`), Logging (`print` ↔ JSON), Shutdown (đột ngột ↔ graceful). Cột "Tại sao quan trọng" viết bằng lời của bạn.

Xong: Terminal 1 bấm **Ctrl + C**. Về gốc repo:
```bash
cd ../..
```

---

## PHẦN 3 — CP2: Part 2 · Docker (30 phút) — cần mở Docker Desktop

### Bước 1. Đọc Dockerfile (Exercise 2.1)
Mở `02-docker/develop/Dockerfile`. 📝 Trả lời 4 câu:
1. Base image: xem dòng `FROM`.
2. Working directory: xem dòng `WORKDIR`.
3. Vì sao `COPY requirements.txt` trước khi copy code: Docker lưu "lớp" (layer) đã build. Thư viện ít đổi, code đổi liên tục; copy thư viện trước thì lần build sau Docker dùng lại lớp cài thư viện, không phải cài lại → build nhanh hơn.
4. `CMD` và `ENTRYPOINT`: `CMD` là lệnh mặc định, có thể bị thay khi `docker run ... <lệnh khác>`; `ENTRYPOINT` là lệnh cố định luôn chạy, phần thêm vào chỉ là tham số. (Viết lại bằng lời của bạn.)

### Bước 2. Build và chạy image develop (Exercise 2.2)
⚠️ Build **từ gốc repo**, không `cd` vào thư mục con. Kiểm tra đang ở gốc repo:
```bash
pwd
```
🟢 Dòng in ra kết thúc bằng `...-Deployment-Benchmark-Observability`.

```bash
docker build -f 02-docker/develop/Dockerfile -t my-agent:develop .
docker run --rm -p 8000:8000 my-agent:develop
```
Terminal 2:
```bash
curl -X POST "http://localhost:8000/ask?question=What%20is%20Docker"
```
📝 Dán kết quả vào **Exercise 2.2**. Terminal 1 bấm **Ctrl + C** để tắt container.

### Bước 3. Build bản multi-stage và đo dung lượng (Exercise 2.3)
```bash
docker build -f 02-docker/production/Dockerfile -t my-agent:advanced .
docker images | grep my-agent
```
📝 Ghi cột **SIZE** của `develop` và `advanced` (số của máy bạn). Tính chênh lệch:
`% giảm = (develop − advanced) / develop × 100`. Ví dụ tính nhanh trong Terminal (thay số của bạn):
```bash
python -c "d=1000; a=250; print(round((d-a)/d*100,1), '%')"
```
Mở `02-docker/production/Dockerfile`, 📝 viết: stage 1 (`builder`) cài thư viện; stage 2 (`runtime`) chỉ chép thành phẩm sang image `slim`, chạy bằng user không phải root → nhỏ hơn vì không mang theo công cụ build.

### Bước 4. Chạy cả stack bằng Docker Compose (Exercise 2.4)
```bash
cd 02-docker/production
touch .env.local
docker compose -p k5-day14-docker up -d --build
docker compose -p k5-day14-docker ps
```
🟢 Thấy các service `agent`, `redis`, `qdrant`, `nginx` ở trạng thái running/healthy (chờ khoảng 30 giây).

```bash
curl http://localhost/health
curl -X POST http://localhost/ask -H "Content-Type: application/json" -d '{"question": "Explain microservices"}'
```
📝 Dán kết quả. Mở `docker-compose.yml`, 📝 vẽ/viết sơ đồ: người dùng → **nginx** (cổng 80) → **agent** → **redis** + **qdrant**, tất cả nằm chung mạng nội bộ `internal`, chỉ nginx mở cổng ra ngoài.

Tắt stack và về gốc repo:
```bash
docker compose -p k5-day14-docker down
cd ../..
```

---

## PHẦN 4 — CP3: Part 4 · API Security (25 phút)

### Bước 1. API key (Exercise 4.1)
Terminal 1:
```bash
cd 04-api-gateway/develop
pip install -r requirements.txt
AGENT_API_KEY=secret-key-123 python app.py
```
Terminal 2:
```bash
curl -i -X POST http://localhost:8000/ask -H "Content-Type: application/json" -d '{"question": "Hello"}'
curl -i -X POST http://localhost:8000/ask -H "X-API-Key: secret-key-123" -H "Content-Type: application/json" -d '{"question": "Hello"}'
```
🟢 Lệnh 1 có dòng đầu `HTTP/1.1 401`, lệnh 2 có `HTTP/1.1 200`. 📝 Dán cả hai vào **4.1**. Mở `app.py`, 📝 trả lời: key được kiểm ở hàm nào, sai key thì sao, đổi key (rotate) bằng cách nào (đổi biến môi trường rồi khởi động lại, không sửa code).

Terminal 1 → **Ctrl + C**.

### Bước 2. JWT (Exercise 4.2)
Terminal 1:
```bash
cd ../production
pip install -r requirements.txt
python app.py
```
Terminal 2 — lấy token và lưu vào biến `TOKEN`:
```bash
TOKEN=$(curl -s -X POST http://localhost:8000/auth/token -H "Content-Type: application/json" -d '{"username": "student", "password": "demo123"}' | python -c "import sys,json; print(json.load(sys.stdin)['access_token'])")
echo ${TOKEN:0:15}...
curl -i -X POST http://localhost:8000/ask -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" -d '{"question": "Explain JWT"}'
```
🟢 Lệnh cuối trả `HTTP/1.1 200`. 📝 Dán vào **4.2**, ⚠️ **xoá bớt token** trước khi dán (chỉ để vài ký tự đầu rồi `...`).

### Bước 3. Rate limit (Exercise 4.3)
Vẫn ở Terminal 2 (biến `TOKEN` còn đó):
```bash
for i in {1..15}; do
  curl -s -o /dev/null -w "Request $i -> %{http_code}\n" -X POST http://localhost:8000/ask \
    -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" \
    -d "{\"question\": \"Test $i\"}"
done
curl -i -X POST http://localhost:8000/ask -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" -d '{"question": "one more"}'
```
🟢 Khoảng sau request thứ 10 bắt đầu thấy `429`; lệnh cuối có dòng `HTTP/1.1 429`. 📝 Dán cả hai phần. Mở `rate_limiter.py`, 📝 trả lời: thuật toán (sliding window: giữ danh sách thời điểm request trong 60 giây gần nhất), giới hạn bao nhiêu request/phút cho user thường và admin, admin "vượt" giới hạn bằng cách dùng bộ giới hạn riêng nới rộng.

### Bước 4. Cost guard (Exercise 4.4)
Mở `cost_guard.py`. 📝 Giải thích bằng lời của bạn: trước khi gọi AI thì kiểm tra số tiền đã tiêu trong ngày/tháng, vượt ngân sách thì trả **402**; sau khi gọi thì cộng chi phí (tính theo token) vào sổ; bản thật nên lưu sổ này trong **Redis** để nhiều bản agent dùng chung và không mất khi khởi động lại; có thể đặt key theo tháng (`budget:<user>:<YYYY-MM>`) để tự reset đầu tháng.

Terminal 1 → **Ctrl + C**, rồi về gốc repo:
```bash
cd ../..
```

---

## PHẦN 5 — CP4: Part 5 · Scaling & Reliability (20 phút)

### Bước 1. Health check và tắt máy lịch sự (Exercise 5.1, 5.2)
Terminal 1:
```bash
cd 05-scaling-reliability/develop
pip install -r requirements.txt
python app.py
```
Terminal 2:
```bash
curl http://localhost:8000/health
curl http://localhost:8000/ready
```
Thử tắt lịch sự: Terminal 1 bấm **Ctrl + C** để tắt, rồi dán khối này vào Terminal 1:
```bash
python app.py &
PID=$!
sleep 3
curl -s -X POST "http://localhost:8000/ask?question=Long%20task" &
sleep 0.2
kill -TERM $PID
wait
```
🟢 Câu trả lời của request vẫn in ra trước khi server tắt, log có dòng nói đang shutdown. 📝 Ghi vào mục Part 5: `/health` (liveness: còn sống không → không thì restart) khác `/ready` (readiness: sẵn sàng nhận khách chưa → chưa thì tạm ngừng gửi khách) ở đâu; request có hoàn thành khi nhận SIGTERM không.

### Bước 2. Chạy 3 bản agent + Redis + Nginx (Exercise 5.3–5.5)
```bash
cd ../production
touch .env.local
docker compose -p k5-day14-scaling up -d --build --scale agent=3
docker compose -p k5-day14-scaling ps
python test_stateless.py
```
🟢 Thấy 3 container `agent`, script gửi 5 câu trong cùng một cuộc trò chuyện rồi đọc lại lịch sử, lịch sử vẫn đủ dù các câu rơi vào các bản agent khác nhau. 📝 Dán output và giải thích: state (lịch sử) nằm trong Redis chứ không nằm trong RAM của từng bản, nên bản nào trả lời cũng đọc được.

⚠️ Stack này dùng cổng **8080** và endpoint **`POST /chat`**, không phải cổng 80 và `/ask`.

Xem request được chia cho các bản:
```bash
docker compose -p k5-day14-scaling logs agent | tail -20
```
Tắt stack và về gốc repo:
```bash
docker compose -p k5-day14-scaling down
cd ../..
```

---

## PHẦN 6 — CP5: Part 6 · Final Project, 60 điểm (60 phút)

Mục tiêu: script chấm báo **`PASS 12/12`**. Sơ đồ "Part 6: kiến trúc agent production" trong chat cho thấy các mảnh ghép.

### Bước 0. Cài thư viện và chạy script chấm lần đầu
```bash
cd 06-lab-complete
pip install -r requirements.txt
python check_production_ready.py --static-only
```
🟢 Lần này **hầu hết là ❌**, bình thường, vì bản khung chưa làm gì.

Cách sửa từng file: Explorer bên trái → mở đúng file → **Cmd + A** (chọn hết) → **Cmd + V** (dán code bên dưới, thay toàn bộ nội dung cũ) → **Cmd + S** (lưu). Làm lần lượt theo thứ tự dưới đây. Mỗi file có phần **Đọc hiểu** để bạn giải thích được với Lab Coach.

### Bước 1. `app/config.py` — đọc cấu hình từ biến môi trường (tiêu chí 9)
```python
"""
Config — 12-Factor: mọi cấu hình đọc từ biến môi trường.
"""
import os
from dataclasses import dataclass, field


def _env_int(name: str, default: int) -> int:
    return int(os.getenv(name, str(default)))


def _env_float(name: str, default: float) -> float:
    return float(os.getenv(name, str(default)))


@dataclass
class Settings:
    port: int = field(default_factory=lambda: _env_int("PORT", 8000))
    environment: str = field(default_factory=lambda: os.getenv("ENVIRONMENT", "development"))
    agent_api_key: str = field(default_factory=lambda: os.getenv("AGENT_API_KEY", ""))
    redis_url: str = field(default_factory=lambda: os.getenv("REDIS_URL", "redis://localhost:6379/0"))
    rate_limit_per_minute: int = field(default_factory=lambda: _env_int("RATE_LIMIT_PER_MINUTE", 10))
    daily_budget_usd: float = field(default_factory=lambda: _env_float("DAILY_BUDGET_USD", 1.0))


settings = Settings()
```
**Đọc hiểu:** `os.getenv("TÊN", mặc định)` lấy giá trị từ biến môi trường; không có thì dùng giá trị mặc định để chạy local được. API key mặc định là rỗng, tức không có key nào hợp lệ cho tới khi bạn tự đặt, nên không có secret nào nằm trong code.

### Bước 2. `app/redis_client.py` — nối Redis (dùng cho tiêu chí 5, 7, 8)
```python
"""
Kết nối Redis dùng chung cho rate limiter và cost guard.
"""
import redis

from app.config import settings

# from_url chỉ tạo client, chưa kết nối ngay → app vẫn khởi động được khi Redis chưa sẵn sàng
r = redis.from_url(
    settings.redis_url,
    decode_responses=True,
    socket_connect_timeout=2,
    socket_timeout=2,
)


def redis_healthy() -> bool:
    try:
        return bool(r.ping())
    except redis.RedisError:
        return False
```
**Đọc hiểu:** `r` là "đường dây" tới Redis. `redis_healthy()` gửi lệnh `PING`; Redis trả lời thì `True`, mất kết nối thì `False`. Đặt timeout 2 giây để `/ready` không bị treo khi Redis chết.

### Bước 3. `app/auth.py` — kiểm tra API key (tiêu chí 6)
```python
"""
API Key authentication (tiêu chí 6).

  • Client gửi header  X-API-Key: <key>
  • Key phải trùng biến môi trường AGENT_API_KEY
  • Thiếu hoặc sai key → HTTP 401
"""
import secrets

from fastapi import HTTPException, Security
from fastapi.security import APIKeyHeader

from app.config import settings

api_key_header = APIKeyHeader(name="X-API-Key", auto_error=False)


def verify_api_key(api_key: str | None = Security(api_key_header)) -> str:
    """Dependency cho FastAPI — dùng trong /ask: Depends(verify_api_key)."""
    expected = settings.agent_api_key
    if not api_key or not expected or not secrets.compare_digest(api_key, expected):
        raise HTTPException(status_code=401, detail="Missing or invalid API key")
    return api_key
```
**Đọc hiểu:** FastAPI đọc header `X-API-Key`. Thiếu key, server chưa đặt key, hoặc key không khớp → trả **401**. `secrets.compare_digest` so sánh kiểu chống đoán key qua thời gian phản hồi. `auto_error=False` để tự trả 401 (mặc định FastAPI trả 403).

### Bước 4. `app/rate_limiter.py` — giới hạn tần suất (tiêu chí 7)
```python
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
```
**Đọc hiểu:** Mỗi API key có một "sổ" trong Redis (kiểu sorted set) ghi thời điểm từng request. Mỗi lần có request: xoá các dòng cũ hơn 60 giây → đếm số dòng còn lại → nếu đã đủ giới hạn thì trả **429** kèm `Retry-After` (bao nhiêu giây nữa được hỏi tiếp) → nếu chưa thì ghi thêm một dòng. Sổ nằm ở Redis nên tắt bật agent hay chạy nhiều bản vẫn đếm chung. Đây là thuật toán sliding window, giống Part 4 nhưng chuyển từ RAM sang Redis.

### Bước 5. `app/cost_guard.py` — người giữ ví (tiêu chí 8)
```python
"""
Cost guard (tiêu chí 8).

  • Cộng dồn chi phí LLM (tính theo token) vào Redis, theo từng ngày
  • Tổng chi phí vượt DAILY_BUDGET_USD → HTTP 402
"""
import time

from fastapi import HTTPException

from app.config import settings
from app.redis_client import r

# Giá USD / 1K tokens (tham khảo gpt-4o-mini)
PRICE_INPUT_PER_1K = 0.00015
PRICE_OUTPUT_PER_1K = 0.0006


def _today_key() -> str:
    return "cost:" + time.strftime("%Y-%m-%d", time.gmtime())


def check_budget() -> None:
    """Gọi TRƯỚC khi gọi LLM. Hết budget → HTTP 402."""
    spent = float(r.get(_today_key()) or 0)
    if spent >= settings.daily_budget_usd:
        raise HTTPException(status_code=402, detail="Daily budget exceeded")


def record_cost(input_tokens: int, output_tokens: int) -> float:
    """Gọi SAU khi gọi LLM. Cộng chi phí của request vào tổng, trả về chi phí request."""
    cost = input_tokens / 1000 * PRICE_INPUT_PER_1K + output_tokens / 1000 * PRICE_OUTPUT_PER_1K
    key = _today_key()
    pipe = r.pipeline()
    pipe.incrbyfloat(key, cost)
    pipe.expire(key, 2 * 24 * 3600)  # tự xoá sau 2 ngày
    pipe.execute()
    return cost
```
**Đọc hiểu:** Sổ tiền theo ngày, tên kiểu `cost:2026-11-26`, nằm trong Redis. Trước khi gọi AI: đọc tổng đã tiêu, đã chạm ngân sách thì trả **402**. Sau khi gọi AI: tính tiền = số token × đơn giá, cộng vào sổ. Sang ngày mới thì tên sổ đổi nên tự bắt đầu lại từ 0.

### Bước 6. `app/main.py` — ráp tất cả (tiêu chí 4, 5, 6, 7, 8, 10, 11)
```python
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
```
**Đọc hiểu:**
- `JsonFormatter`: biến mỗi dòng log thành một gói JSON có giờ, mức độ, sự kiện. Middleware `log_requests` ghi một dòng cho mỗi request (đường dẫn, mã trạng thái, số ms).
- `/health` luôn trả 200 (không đụng tới Redis). `/ready` hỏi Redis, mất Redis thì 503.
- `/ask` đi qua 3 cửa theo đúng thứ tự: chìa khoá (401) → tần suất (429) → ngân sách (402) → gọi AI → cộng tiền.
- Câu hỏi rỗng hoặc dài quá 2000 ký tự → FastAPI tự trả **422** (lỗi rõ ràng). Lỗi bất ngờ → 500 chỉ ghi "Internal server error", không lộ stack trace ra ngoài (rubric: xử lý lỗi, 5 điểm).
- Tắt máy lịch sự: uvicorn tự xử lý SIGTERM (ngừng nhận khách mới, chờ khách đang dở xong). `lifespan` là chỗ dọn dẹp khi tắt. Không tự viết signal handler, vì viết sai sẽ chặn mất handler của uvicorn làm process không tắt.

### Bước 7. Chạy script chấm nhanh (chưa cần Docker)
```bash
python check_production_ready.py --skip-docker
```
🟢 Các tiêu chí 2–12 phần lớn đã ✅ (Dockerfile còn ❌ vì chưa sửa). Nếu có ❌ khác, đọc dòng chi tiết ngay dưới nó.

### Bước 8. `Dockerfile` — đóng hộp chuẩn (tiêu chí 1, 11)
```dockerfile
# ---------- Stage 1: builder — cài thư viện ----------
FROM python:3.11-slim AS builder

WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir --prefix=/install -r requirements.txt

# ---------- Stage 2: runtime — chỉ chép thành phẩm ----------
FROM python:3.11-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PORT=8000

RUN useradd --create-home --uid 1000 appuser
WORKDIR /app

COPY --from=builder /install /usr/local
COPY app/ ./app/
COPY utils/ ./utils/

USER appuser
EXPOSE 8000

HEALTHCHECK --interval=30s --timeout=3s --start-period=10s --retries=3 \
    CMD python -c "import os, urllib.request; urllib.request.urlopen(f'http://127.0.0.1:{os.environ.get(\"PORT\", \"8000\")}/health', timeout=2)" || exit 1

# exec → uvicorn là PID 1, nhận SIGTERM trực tiếp khi `docker stop`
CMD ["sh", "-c", "exec uvicorn app.main:app --host 0.0.0.0 --port ${PORT:-8000}"]
```
**Đọc hiểu:** 2 lệnh `FROM` = 2 giai đoạn. Giai đoạn 1 cài thư viện vào `/install`; giai đoạn 2 lấy image `slim` sạch, chỉ chép thư viện đã cài + code, tạo user `appuser` và chạy bằng user đó (non-root). `HEALTHCHECK` tự gọi `/health` mỗi 30 giây. `${PORT:-8000}` = dùng cổng Railway cấp, không có thì 8000. `exec` làm uvicorn thành tiến trình số 1 (PID 1) trong hộp để nhận được tín hiệu tắt từ `docker stop`.

### Bước 9. `.dockerignore` (tiêu chí 3)
```text
# Secrets
.env
.env.*
!.env.example

# Python cache
__pycache__/
*.pyc

# Virtualenv
venv/
.venv/

# Không cần trong image
.git/
*.md
benchmark-observability/
check_production_ready.py
```
**Đọc hiểu:** những thứ không được bỏ vào hộp: file mật khẩu `.env` (giữ lại `.env.example`), rác Python, thư mục môi trường ảo, tài liệu, phần Part 7.

### Bước 10. `docker-compose.yml` — agent + Redis (tiêu chí 2)
```yaml
services:
  agent:
    build: .
    ports:
      - "8000:8000"
    env_file:
      - path: .env
        required: false
    environment:
      REDIS_URL: redis://redis:6379/0
    depends_on:
      redis:
        condition: service_healthy

  redis:
    image: redis:7-alpine
    healthcheck:
      test: ["CMD", "redis-cli", "ping"]
      interval: 5s
      timeout: 3s
      retries: 5
```
**Đọc hiểu:** 2 hộp: `agent` build từ Dockerfile, `redis` lấy image có sẵn. Trong mạng của compose, hộp agent gọi hộp kia bằng tên `redis`, nên `REDIS_URL=redis://redis:6379/0`. `depends_on ... service_healthy`: chờ Redis khoẻ rồi mới bật agent. `.env` có thì đọc, không có cũng chạy được.

### Bước 11. `.env.example` (tiêu chí 9)
```text
# Dùng: cp .env.example .env  rồi điền giá trị thật vào .env (file .env không được commit)
PORT=8000
ENVIRONMENT=development
AGENT_API_KEY=change-me
REDIS_URL=redis://localhost:6379/0
RATE_LIMIT_PER_MINUTE=10
DAILY_BUDGET_USD=1.0
```

### Bước 12. `railway.toml` (tiêu chí 12)
```toml
[build]
builder = "DOCKERFILE"
dockerfilePath = "Dockerfile"

[deploy]
healthcheckPath = "/health"
healthcheckTimeout = 100
restartPolicyType = "ON_FAILURE"
restartPolicyMaxRetries = 3
```
⚠️ **Không sửa `render.yaml`**: để nguyên (chỉ có comment). Script chỉ cần một trong hai file, và file nào có nội dung thì phải đúng.

### Bước 13. Chạy thử bằng Docker Compose
Mở Docker Desktop trước. Trong Terminal (đang ở `06-lab-complete`):
```bash
echo "AGENT_API_KEY=dev-key" > .env
docker compose -p k5-day14-final up -d --build
sleep 8
curl http://localhost:8000/health
curl http://localhost:8000/ready
curl -i -X POST http://localhost:8000/ask -H "X-API-Key: dev-key" -H "Content-Type: application/json" -d '{"question": "What is deployment?"}'
docker compose -p k5-day14-final logs agent | tail -5
docker compose -p k5-day14-final down
```
🟢 `/health` → `{"status":"ok"}`, `/ready` → `{"status":"ready","redis":"ok"}`, `/ask` → `HTTP/1.1 200`, log có các dòng JSON `{"ts": ..., "event": "request", ...}`.
File `.env` này nằm trong `.gitignore`, sẽ không bị đẩy lên GitHub.

### Bước 14. Chấm đầy đủ (bắt buộc có Docker) — tự chấm điểm Part 6
```bash
python check_production_ready.py
```
Lần đầu mất vài phút vì phải build image. 🟢 Cuối cùng phải thấy:
```text
  Result: 12/12 tiêu chí đạt · 41/41 checks passed
  🎉 PASS 12/12 — PRODUCTION READY! Deploy nào!
```
📝 Bôi đen từ dòng `📋 Checklist Deliverable` tới dòng `PASS 12/12`, **Cmd + C**, dán vào mục **Part 6** của `MISSION_ANSWERS.md`.

**Tự quy ra điểm Part 6:** mỗi tiêu chí ✅ ứng với các mục con trong bảng 60 điểm của `RUBRIC.md`. `PASS 12/12` + deploy chạy được (Phần 7) + `DEPLOYMENT.md` + ảnh = đủ 60. Mục nào ❌ hoặc ⚠️ là mất trọn điểm mục đó.

Hay gặp:
| Thông báo | Nghĩa | Cách sửa |
|---|---|---|
| ⚠️ "Docker daemon chưa chạy" | Chưa mở Docker Desktop | Mở Docker Desktop, chờ "Engine running", chạy lại |
| ❌ "thiếu fastapi" | Chưa bật `.venv` hoặc chưa cài | `source ../.venv/bin/activate` rồi `pip install -r requirements.txt` |
| ❌ "exit code 137" ở docker stop | uvicorn không phải PID 1 | Kiểm tra dòng `CMD` có chữ `exec` |
| ❌ ".env nằm trong .gitignore" | Lỡ sửa `.gitignore` | Trả lại dòng `.env` trong `.gitignore` ở gốc repo |

### Bước 15. Commit và đẩy lên GitHub
Về gốc repo và kiểm tra file `.env` **không** có trong danh sách sẽ commit:
```bash
cd ..
git status
```
🟢 Danh sách file đổi có `06-lab-complete/app/...`, `Dockerfile`, ... và **không có** dòng nào `.env` (chỉ `.env.example` là được).
```bash
git add -A
git commit -m "Part 6: production-ready agent, PASS 12/12"
git push
```
Lần đầu `git push`, VS Code có thể hiện hộp "The extension 'GitHub' wants to sign in using GitHub" → bấm **Allow** → trình duyệt mở → bấm **Authorize** → quay lại VS Code. Nếu Terminal hỏi Password: dán **Personal Access Token** (GitHub → ảnh đại diện → Settings → Developer settings → Personal access tokens → Tokens (classic) → Generate new token → tick `repo`), không phải mật khẩu GitHub.

---

## PHẦN 7 — CP6: Part 3 · Deploy agent Part 6 lên Railway (25 phút)

Cách dưới đây làm hoàn toàn trên trang web Railway, không cần cài Railway CLI.

⚠️ Nếu Railway đòi nhập thẻ thanh toán mà bạn không muốn, dừng lại và báo Lab Coach (RULES mục 5).

### Bước 1. Tạo project từ GitHub
1. Vào https://railway.com → **Login** → **Login with GitHub** → **Authorize Railway**.
2. Bấm **New Project** (hoặc **+ New**) → **Deploy from GitHub repo** → nếu được hỏi thì bấm **Configure GitHub App** → chọn **Only select repositories** → chọn repo `K5-L3B-DAY14-...` → **Install & Authorize**.
3. Quay lại Railway, chọn repo `K5-L3B-DAY14-...`. Railway tạo một ô (service) và thử deploy ngay. Lần đầu có thể **Failed**, bình thường, vì chưa chỉ thư mục.

### Bước 2. Chỉ cho Railway thư mục `06-lab-complete`
1. Bấm vào ô service vừa tạo → tab **Settings**.
2. Mục **Source** → **Root Directory** → gõ `/06-lab-complete` → bấm dấu ✓ (hoặc Enter).
3. Mục **Config-as-code** (Railway Config File) → bấm **Add File Path** → gõ `/06-lab-complete/railway.toml` → ✓.
   (Railway không tự tìm `railway.toml` trong thư mục con, phải ghi đường dẫn đầy đủ.)

### Bước 3. Thêm Redis
1. Ở màn hình project (nền lưới), bấm **+ Create** (hoặc **+ New**) → **Database** → **Add Redis**.
2. Chờ ô **Redis** chuyển xanh (Active).

### Bước 4. Đặt biến môi trường cho agent
1. Bấm ô service agent → tab **Variables** → **+ New Variable**:
   - Name `AGENT_API_KEY` → Value: tự nghĩ một chuỗi khó đoán, ví dụ tạo bằng lệnh dưới, copy kết quả:
     ```bash
     python -c "import secrets; print(secrets.token_urlsafe(24))"
     ```
     ⚠️ Lưu key này vào **Ghi chú** trên Mac (không lưu vào repo). Lát nữa cần dùng để test.
   - Name `REDIS_URL` → Value: gõ đúng `${{Redis.REDIS_URL}}` (Railway sẽ gợi ý, chọn biến `REDIS_URL` của Redis).
   - Name `ENVIRONMENT` → Value `production`.
   - Name `RATE_LIMIT_PER_MINUTE` → `10`. Name `DAILY_BUDGET_USD` → `1.0`.
2. Bấm **Deploy** (hoặc **Apply changes**) ở thanh trên cùng.
   Không cần đặt `PORT`: Railway tự cấp, Dockerfile đã đọc `${PORT}`.

### Bước 5. Lấy URL public
1. Ô agent → tab **Settings** → mục **Networking** → **Generate Domain** → Railway hỏi cổng thì để trống hoặc nhập `8080` theo gợi ý của Railway → bấm **Generate Domain**.
2. Copy địa chỉ dạng `https://xxxx.up.railway.app`.
3. Tab **Deployments** → chờ bản mới nhất ghi **Success / Active**. Nếu **Failed** → bấm vào → **View logs** → chụp màn hình gửi mình.

### Bước 6. Tự kiểm tra 4 lệnh (CP6)
Trong Terminal VS Code (thay 2 giá trị trong ngoặc kép):
```bash
BASE="https://xxxx.up.railway.app"
AGENT_API_KEY="key-ban-vua-tao"
curl -sS -o /dev/null -w '%{http_code}\n' "$BASE/health"
curl -sS -o /dev/null -w '%{http_code}\n' "$BASE/ready"
curl -sS -o /dev/null -w '%{http_code}\n' -X POST "$BASE/ask" -H 'Content-Type: application/json' -d '{"question":"Hello"}'
curl -sS -o /dev/null -w '%{http_code}\n' -X POST "$BASE/ask" -H 'Content-Type: application/json' -H "X-API-Key: $AGENT_API_KEY" -d '{"question":"Hello"}'
```
🟢 Lần lượt `200`, `200`, `401`, `200`. Nếu `/ready` ra `503` → Redis chưa nối: kiểm tra lại biến `REDIS_URL`.

Chấm thêm URL bằng script:
```bash
cd 06-lab-complete
python check_production_ready.py --public-url "$BASE"
cd ..
```

### Bước 7. Chụp 3 ảnh (Cmd + Shift + 4, kéo chọn vùng, ảnh lưu ra Desktop)
- `dashboard.png`: màn hình project Railway thấy ô agent + Redis.
- `running.png`: tab Deployments thấy bản **Active/Success**.
- `test.png`: Terminal VS Code với 4 mã `200 200 401 200`.
Đổi tên ảnh trên Desktop (bấm vào tên, Enter, gõ tên mới) → kéo thả vào thư mục `screenshots` trong Explorer của VS Code.

### Bước 8. Viết `DEPLOYMENT.md`
Mở `DEPLOYMENT.md`, dán rồi sửa URL:
````markdown
# Deployment Information

## Public URL
https://xxxx.up.railway.app

## Platform
Railway (Root Directory `/06-lab-complete`, config `/06-lab-complete/railway.toml`, Redis plugin)

## Test Commands
```bash
BASE="https://xxxx.up.railway.app"
curl -sS -o /dev/null -w '%{http_code}\n' "$BASE/health"   # 200
curl -sS -o /dev/null -w '%{http_code}\n' "$BASE/ready"    # 200
curl -sS -o /dev/null -w '%{http_code}\n' -X POST "$BASE/ask" -H 'Content-Type: application/json' -d '{"question":"Hello"}'   # 401
curl -sS -o /dev/null -w '%{http_code}\n' -X POST "$BASE/ask" -H 'Content-Type: application/json' -H "X-API-Key: $AGENT_API_KEY" -d '{"question":"Hello"}'   # 200
```

## Environment Variables Set (trên Railway, không ghi trong code)
- AGENT_API_KEY
- REDIS_URL (tham chiếu Redis của Railway)
- ENVIRONMENT
- RATE_LIMIT_PER_MINUTE
- DAILY_BUDGET_USD
- PORT (Railway tự cấp)

## Screenshots
- [Deployment dashboard](screenshots/dashboard.png)
- [Service running](screenshots/running.png)
- [Test results](screenshots/test.png)
````
⚠️ **Không ghi giá trị thật của key** vào file này.

### Bước 9. Phần chữ của Part 3 trong `MISSION_ANSWERS.md`
📝 Điền URL. 📝 So sánh `railway.toml` với `render.yaml` (mở `03-cloud-deployment/render/render.yaml` để xem mẫu): định dạng TOML vs YAML; Railway khai báo builder + healthcheck của một service, Render mô tả cả "blueprint" gồm nhiều service và biến môi trường; secret trên Render dùng `generateValue`/`sync: false`, trên Railway đặt ở tab Variables. 📝 Exercise 3.3: mở `03-cloud-deployment/production-cloud-run/cloudbuild.yaml` và `service.yaml`, viết 3–5 dòng mô tả các bước pipeline theo đúng thứ tự trong file (ví dụ: build image → push lên registry → deploy lên Cloud Run, cấu hình scale/cổng/biến môi trường trong `service.yaml`). Viết theo những gì bạn đọc thấy.

Commit:
```bash
git add -A
git commit -m "Part 3: deploy Railway + DEPLOYMENT.md"
git push
```

---

## PHẦN 8 — CP7: Part 7 bước 1 · Benchmark local (45 phút)

Sơ đồ "Part 7: benchmark và observability" (khung trên) trong chat là phần này.

### Bước 1. Cài thư viện và bật 2 agent
Terminal 1 (từ gốc repo):
```bash
cd 06-lab-complete/benchmark-observability/develop
pip install -r requirements.txt
AGENT_VERSION=v1 PORT=8001 python app.py
```
Terminal 2 (bấm **+**, nhớ `source .venv/bin/activate` nếu chưa có `(.venv)`):
```bash
cd 06-lab-complete/benchmark-observability/develop
AGENT_VERSION=v2 PORT=8002 python app.py
```
Terminal 3 (bấm **+**, bật `.venv`):
```bash
cd 06-lab-complete/benchmark-observability/develop
mkdir -p reports
curl -s -X POST http://localhost:8002/ask -H "Content-Type: application/json" -d '{"question": "Prometheus thu thập metrics như thế nào?"}'
curl -s http://localhost:8002/metrics | grep -v "^#" | head -30
```
📝 Exercise 7.1: trong output `/metrics`, tìm 1 ví dụ mỗi loại: Counter (`http_requests_total`), Gauge (`agent_in_flight_requests`), Histogram (`http_request_duration_seconds_bucket`). Câu hỏi về `route.path`: nếu dùng URL thật làm nhãn, bot gọi hàng nghìn URL lạ sẽ tạo hàng nghìn dòng số liệu mới → Prometheus hết bộ nhớ (cardinality). Viết vào mục 7 trong `BENCHMARK_REPORT.md` hoặc phần ghi chú của bạn.

### Bước 2. Load test 4 mức concurrency (Terminal 3)
```bash
for c in 1 10 50 100; do
  python load_test.py --url http://localhost:8002 --requests 300 --concurrency "$c" --out "reports/load_v2_c${c}.json"
done
```
Lệnh báo ❌ FAIL ở mức nào đó cũng không sao, file vẫn được lưu. 📝 Điền bảng **2.1** trong `BENCHMARK_REPORT.md` từ đúng các file này. Xem nhanh số trong một file:
```bash
python -c "import json; d=json.load(open('reports/load_v2_c10.json')); print('RPS',d['rps'],'| error',d['error_rate'],'| latency',d['latency_ms'],'| SLO',d['slo'])"
```
(Đổi `c10` thành `c1`, `c50`, `c100` cho từng hàng.) `error_rate` là tỷ lệ (0.01 = 1%).

### Bước 3. So sánh MOCK_SLOW_RATE (tail latency)
Mỗi lần: vào **Terminal 2** bấm **Ctrl + C** tắt v2, bật lại với giá trị mới, rồi sang **Terminal 3** chạy load test.

Lần 1 — Terminal 2:
```bash
MOCK_SLOW_RATE=0 AGENT_VERSION=v2 PORT=8002 python app.py
```
Terminal 3:
```bash
python load_test.py --url http://localhost:8002 --requests 300 --concurrency 20 --out reports/load_v2_slow_0.json
```
Lần 2 — Terminal 2: **Ctrl + C**, rồi:
```bash
MOCK_SLOW_RATE=0.03 AGENT_VERSION=v2 PORT=8002 python app.py
```
Terminal 3:
```bash
python load_test.py --url http://localhost:8002 --requests 300 --concurrency 20 --out reports/load_v2_slow_0.03.json
```
Lần 3 — Terminal 2: **Ctrl + C**, rồi:
```bash
MOCK_SLOW_RATE=0.1 AGENT_VERSION=v2 PORT=8002 python app.py
```
Terminal 3:
```bash
python load_test.py --url http://localhost:8002 --requests 300 --concurrency 20 --out reports/load_v2_slow_0.1.json
```
📝 Điền bảng **2.2** (avg, p95, p99) từ 3 file. Nhận xét: chỉ số nào nhảy mạnh nhất (thường là p99), vì sao không đặt SLO theo trung bình.

Cuối cùng trả v2 về mặc định — Terminal 2: **Ctrl + C**, rồi:
```bash
AGENT_VERSION=v2 PORT=8002 python app.py
```

### Bước 4. Eval v1 và v2 (Terminal 3)
```bash
python eval/run_eval.py --url http://localhost:8001 --out reports/eval_v1.json
python eval/run_eval.py --url http://localhost:8002 --out reports/eval_v2.json --baseline reports/eval_v1.json
```
Xem câu v2 làm sai và từ khoá còn thiếu:
```bash
python -c "import json; d=json.load(open('reports/eval_v2.json')); [print(r['id'], r['missing_keywords']) for r in d['results'] if not r['passed']]"
```
🟢 Thường thấy 2 câu `scaling-03` và `security-02`.

### Bước 5. Sửa kho kiến thức để v2 đúng 23/23 (Exercise 7.3)
1. Mở `06-lab-complete/benchmark-observability/develop/utils/mock_llm.py`.
2. **Cmd + F** tìm `"bạn chỉ cần cung cấp image và biến môi trường."),`
3. Đặt con trỏ ở **cuối dòng đó**, bấm **Enter**, dán đoạn dưới (đoạn này nằm **trước** dòng `]` đóng danh sách):
```python
    (["hpa", "kubernetes", "autoscal"],
     "Kubernetes HPA (Horizontal Pod Autoscaler) scale số pod dựa trên CPU, memory "
     "hoặc custom metrics như RPS hay độ dài hàng đợi."),
    (["jwt"],
     "API key là chuỗi bí mật cố định, không tự hết hạn. JWT là token có chữ ký số, chứa "
     "thông tin user và thời điểm hết hạn; server xác minh chữ ký mà không cần tra database."),
```
4. **Cmd + S**. Đối chiếu với từ khoá thiếu ở Bước 4: mỗi tài liệu mới phải chứa đúng các từ đó (ví dụ `cpu`, `memory`, `custom metrics`, `token`, `hết hạn`, `chữ ký`).
5. Terminal 2: **Ctrl + C**, bật lại v2 (app không tự nạp code mới):
```bash
AGENT_VERSION=v2 PORT=8002 python app.py
```
6. Terminal 3 — eval cuối:
```bash
python eval/run_eval.py --url http://localhost:8002 --min-accuracy 1.0 --baseline reports/eval_v2.json --out reports/eval_v2_fixed.json
echo "exit code = $?"
```
🟢 `Accuracy : 100.0% (23/23)`, `Câu bị regression : 0`, `Quality gate ... ✅ PASS`, `exit code = 0`. Đây là phần **tự chấm** của mục "Eval & quality gate" (5 điểm).

Thử cổng chất lượng chặn bản tệ (câu hỏi 4 trong README):
```bash
python eval/run_eval.py --url http://localhost:8001 --baseline reports/eval_v2.json
echo "exit code = $?"
```
🟢 `❌ FAIL` và `exit code = 1` → CI sẽ fail, PR không merge được.

📝 Điền bảng **3** trong `BENCHMARK_REPORT.md` (Accuracy, Avg tokens, Tổng cost, Cost/câu đúng, Quality gate) cho v1, v2, v2 sau sửa. Xem số:
```bash
for f in eval_v1 eval_v2 eval_v2_fixed; do python -c "import json; d=json.load(open('reports/$f.json')); print('$f', d['accuracy'], d['avg_tokens'], d['total_cost_usd'], d['cost_per_correct_usd'], d['quality_gate'])"; done
```
📝 Bảng "Những câu v2 sai": ID, từ khoá thiếu, bạn đã thêm tài liệu gì.

### Bước 6. Job CI chặn merge (Exercise 7.3 ý 2)
Cách đơn giản nhất: 📝 trong `BENCHMARK_REPORT.md` (mục 3) giải thích: `run_eval.py` trả exit code 1 khi accuracy dưới ngưỡng hoặc có regression; trong GitHub Actions, một bước trả exit code khác 0 làm job fail → PR bị chặn merge. Muốn nộp luôn file job: tạo file `.github/workflows/eval.yml` ở gốc repo với nội dung trong `CODE_LAB.md` mục Exercise 7.3 (bấm mở "Solution").

### Bước 7. Tắt agent, gom file, commit
Terminal 1 và 2: **Ctrl + C**. Terminal 3, về gốc repo và chép report ra thư mục nộp:
```bash
cd ../../..
cp -r 06-lab-complete/benchmark-observability/develop/reports/. reports/
ls reports
git add -A
git commit -m "Part 7 step 1: load test + eval reports"
git push
```

---

## PHẦN 9 — CP8: Part 7 bước 2 · Observability stack (sau giờ lab, cần Docker)

Mở Docker Desktop. Từ gốc repo:
```bash
cd 06-lab-complete/benchmark-observability/production
cp .env.example .env
docker compose -p k5-day14-observability up -d --build --scale agent=1
docker compose -p k5-day14-observability ps
```
🟢 Các service `agent`, `nginx`, `prometheus`, `grafana`, `jaeger`, `locust` đều running (chờ 1 phút).

⚠️ Từ đây **mọi** lệnh `docker compose` đều phải có `-p k5-day14-observability`.

### Bước 1. Benchmark scaling: 1 bản rồi 3 bản (tạo 2 file CSV)
```bash
docker compose -p k5-day14-observability run --rm locust -f /mnt/locust/locustfile.py --host http://nginx --headless -u 100 -r 10 -t 2m --csv /mnt/results/scale_1
docker compose -p k5-day14-observability up -d --scale agent=3
sleep 20
docker compose -p k5-day14-observability run --rm locust -f /mnt/locust/locustfile.py --host http://nginx --headless -u 100 -r 10 -t 2m --csv /mnt/results/scale_3
ls benchmark-results
```
Mỗi lần chạy 2 phút. Locust báo lỗi vài request là bình thường. 🟢 Có `scale_1_stats.csv`, `scale_3_stats.csv`. 📝 Bảng **5**: mở 2 file CSV trong VS Code, dùng hàng **Aggregated**: cột `Requests/s` (RPS), `50%` (p50), `95%` (p95), `99%` (p99), `Failure Count`. 📝 Giải thích: nếu p95 gần như không đổi thì nút thắt là bước gọi AI, thêm bản agent không làm AI nhanh hơn.

### Bước 2. Tạo tải liên tục để xem dashboard
Mở Safari → http://localhost:8089 → **Number of users** `30`, **Ramp up** `5`, **Host** để `http://nginx` → bấm **Start**. Để Locust chạy suốt bước 3–5.

### Bước 3. Grafana (Exercise 7.4)
1. Mở tab mới → http://localhost:3000 → đăng nhập `admin` / `admin` → nếu bị hỏi đổi mật khẩu thì bấm **Skip**.
2. Menu trái → **Dashboards** → bấm **Day 14 — AI Agent Overview**.
3. Chờ 1–2 phút cho biểu đồ có dữ liệu → **Cmd + Shift + 4** chụp → lưu `grafana-dashboard.png` vào `screenshots/`.
📝 Trả lời 4 câu 7.4: p95 và avg là bao nhiêu (đọc trên panel), khoảng cách nói gì; panel "Requests/s theo instance" chia có đều không; vì sao input tokens/s lớn hơn output tokens/s (v2 nhét tài liệu tìm được vào câu hỏi gửi AI); `curl -i http://localhost:8080/metrics` trả gì và vì sao:
```bash
curl -i http://localhost:8080/metrics
```
🟢 `404`: Nginx chặn `/metrics`, không cho người ngoài xem số liệu nội bộ.

### Bước 4. Jaeger: trace chậm, trace lỗi (Exercise 7.5)
1. Tab mới → http://localhost:16686 → ô **Service** chọn `observable-agent` → bấm **Find Traces**.
2. Ô sắp xếp góc phải danh sách → chọn **Longest First** → bấm trace đầu tiên → thấy các span (`POST /ask`, `agent.run`, `agent.retrieve_context`, `chat mock-llm-small`). Chụp `jaeger-slow-trace.png`. 📝 Ghi `trace_id` (dãy ký tự trên cùng trang trace), tổng ms, span chậm nhất và số ms vào mục **4.3**.
3. Quay lại trang tìm kiếm → ô **Tags** gõ `error=true` → **Find Traces** → mở 1 trace → bấm vào span `chat ...` → mở **Logs/Events** thấy `exception`. Chụp `jaeger-error-trace.png`.
4. Lấy dòng log có cùng trace_id — Terminal (đang ở thư mục `production`):
```bash
docker compose -p k5-day14-observability logs agent | grep llm_error | head -3
```
Hoặc tìm theo trace_id của trace chậm (thay dãy ký tự):
```bash
docker compose -p k5-day14-observability logs agent | grep "DÁN_TRACE_ID_VÀO_ĐÂY"
```
📝 Dán dòng log JSON vào mục **4.3** (khối ```json).

### Bước 5. Alert: test luật + phá hệ thống (Exercise 7.6)
Test luật báo động:
```bash
docker run --rm -v "$PWD/prometheus:/p" --entrypoint promtool prom/prometheus:v3.16.0 test rules /p/alert_rules_test.yml
```
🟢 `SUCCESS`.

Mở http://localhost:9090 → menu **Alerts**: thấy 4 luật đang `Inactive`. Giữ Locust 30 user đang chạy.

Lưu ý: lệnh `docker compose -p k5-day14-observability up -d` (không có `--scale`) đưa stack về **2 bản agent** như cấu hình gốc trong `docker-compose.yml`. Các thí nghiệm dưới đây chạy trên 2 bản đó.

**Thí nghiệm A (lỗi 20%)**
1. Mở file `06-lab-complete/benchmark-observability/production/.env` trong VS Code → sửa dòng `MOCK_ERROR_RATE=0.01` thành `MOCK_ERROR_RATE=0.2` → **Cmd + S**.
2. Terminal:
```bash
date +%H:%M:%S
docker compose -p k5-day14-observability up -d
```
3. Ghi lại giờ in ra. F5 trang Alerts mỗi 15 giây: `AgentHighErrorRate` chuyển **Pending** → **Firing**. 📝 Ghi giờ lúc Firing → tính số giây.

**Thí nghiệm C (model đắt), làm chồng lên A để có 2 alert cùng Firing**
1. Trong `.env` sửa `LLM_MODEL=mock-llm-small` thành `LLM_MODEL=mock-llm-large` → **Cmd + S**.
2. Terminal:
```bash
date +%H:%M:%S
docker compose -p k5-day14-observability up -d
```
3. Chờ `LLMCostBurnRateHigh` Firing (luật cần kéo dài 2 phút, nên mất vài phút). Khi **cả hai** cùng Firing → chụp trang Alerts → `prometheus-alert-firing.png`. Nếu sau khoảng 8 phút vẫn không Firing, làm thêm Thí nghiệm B (sửa `MOCK_SLOW_RATE=0.3`) để có alert `AgentHighLatencyP95`.

**Thí nghiệm D (mất 1 bản agent)** — xem tên container:
```bash
docker compose -p k5-day14-observability ps agent
docker pause k5-day14-observability-agent-1
```
Chờ `AgentInstanceDown` Firing, ghi thời gian, rồi:
```bash
docker unpause k5-day14-observability-agent-1
```

**Thí nghiệm E (đổi về v1)**: trong `.env` sửa `AGENT_VERSION=v2` thành `AGENT_VERSION=v1`, chạy `docker compose -p k5-day14-observability up -d`, quan sát: không alert nào Firing. 📝 Trả lời: lỗi chất lượng chỉ phát hiện được bằng eval (chạy bộ đề vàng định kỳ, hoặc chấm mẫu câu trả lời thật), không phải bằng metric hạ tầng.

📝 Điền bảng **4.2** (alert nào, thời gian tới Firing, panel nào thể hiện rõ). Thí nghiệm nào không làm thì ghi "không làm".

**Trả lại cấu hình** sau khi xong: chép đè `.env` bằng bản mẫu và áp dụng:
```bash
cp .env.example .env
docker compose -p k5-day14-observability up -d
```

### Bước 6. Chép CSV ra thư mục nộp và dọn stack
Dừng Locust trên web (nút **Stop**). Rồi:
```bash
cd ../../..
cp -r 06-lab-complete/benchmark-observability/production/benchmark-results/. benchmark-results/
ls benchmark-results screenshots
cd 06-lab-complete/benchmark-observability/production
docker compose -p k5-day14-observability down -v
cd ../../..
```
⚠️ Chỉ `down -v` **sau khi** đã chụp đủ ảnh và chép log.

### Bước 7. Hoàn thiện `BENCHMARK_REPORT.md`
Điền hết các mục còn trống (Họ tên: Trương Thị Thu Hà, ngày chạy, môi trường: đời Mac + chip + RAM, mục 1 SLO, mục 6 kết luận). Mọi số phải khớp file trong `reports/` và `benchmark-results/`.

---

## PHẦN 10 — Kiểm tra trước khi nộp (tự chấm toàn bài)

Từ gốc repo:
```bash
ls MISSION_ANSWERS.md DEPLOYMENT.md BENCHMARK_REPORT.md
ls reports
ls benchmark-results
ls screenshots
git log --all --oneline -- '*.env' '.env'
```
🟢
- `reports` có: `load_v2_c1.json`, `load_v2_c10.json`, `load_v2_c50.json`, `load_v2_c100.json`, `load_v2_slow_0.json`, `load_v2_slow_0.03.json`, `load_v2_slow_0.1.json`, `eval_v1.json`, `eval_v2.json`, `eval_v2_fixed.json`.
- `benchmark-results` có `scale_1_stats.csv`, `scale_3_stats.csv`.
- `screenshots` có 7 ảnh: `dashboard.png`, `running.png`, `test.png`, `grafana-dashboard.png`, `jaeger-slow-trace.png`, `jaeger-error-trace.png`, `prometheus-alert-firing.png`.
- Lệnh `git log ... .env` **không in gì**.

Chạy lại script chấm Part 6 lần cuối (có Docker):
```bash
cd 06-lab-complete && python check_production_ready.py && cd ..
```

### Bảng tự chấm (điền ✅ khi có đủ bằng chứng)

| Hạng mục | Điểm | Bằng chứng cần có | Tự chấm |
|---|---:|---|---|
| Part 1 | 8 | ≥ 5 anti-pattern có số dòng, kết quả gọi develop, bảng so sánh có cột giải thích | |
| Part 2 | 8 | 4 câu 2.1, kết quả gọi container, MB đo được + %, sơ đồ stack 2.4 + kết quả test Nginx | |
| Part 3 | 8 | URL chạy 4 lệnh CP6 (4đ) + so sánh railway/render (3đ) + 3–5 dòng Cloud Run (1đ) | |
| Part 4 | 8 | Output `curl -i` 401 / 200 / 429 (che token), giải thích cost guard | |
| Part 5 | 8 | Giải thích health/ready, graceful, output `test_stateless.py` | |
| Part 6 | 60 | `PASS 12/12` + `DEPLOYMENT.md` có URL chạy + ảnh | |
| Part 7 load test | 4 | Bảng 4 mức concurrency + bảng MOCK_SLOW_RATE | |
| Part 7 eval | 5 | v1 vs v2, v2 23/23 không regression, giải thích exit code chặn merge | |
| Part 7 stack | 4 | Ảnh Grafana có tải, trả lời 7.4 | |
| Part 7 tracing | 3 | Ảnh trace chậm (span + ms), `trace_id` khớp 1 dòng log | |
| Part 7 alerts | 4 | Ảnh ≥ 2 alert Firing, thời gian tới Firing, phân tích | |
| **Tổng thô** | **120** | Quy đổi: `điểm = tổng × 100 / 120`, đạt ≥ 70 | |

Nhớ điền mục **AI log** trong `MISSION_ANSWERS.md` (ghi rằng dùng Claude để: giải thích bài, gợi ý code Part 6 và đoạn sửa KNOWLEDGE_BASE; bạn đã tự chạy `check_production_ready.py`, eval và đọc hiểu từng file).

### Commit cuối và nộp
```bash
git add -A
git commit -m "Day 14: submission"
git push
```
1. Mở repo trên GitHub ở cửa sổ ẩn danh Safari (**Cmd + Shift + N**) để chắc không bị 404.
2. Copy link repo (thanh địa chỉ) → dán lên **LMS** trước **23:59**.

Kẹt ở bước nào: chụp màn hình Terminal (Cmd + Shift + 4) và gửi mình, kèm tên bước.
