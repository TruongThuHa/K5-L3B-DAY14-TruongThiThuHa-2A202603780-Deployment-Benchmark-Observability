# Benchmark & Observability Report — Day 14

> Mọi con số lấy từ report JSON / CSV / screenshot thật trong repo (`reports/`, `benchmark-results/`, `screenshots/`, `lab14_outputs/`), không ước lượng.

**Họ tên:** Trương Thị Thu Hà
**Ngày chạy:** 26/11/2026
**Môi trường:** MacBook Air (Apple Silicon, arm64), macOS, Docker Desktop, Python 3.11 (venv)

---

## 1. SLO của agent

| SLI | SLO | Lý do chọn ngưỡng này |
|---|---|---|
| p95 latency `/ask` | < 500 ms | Mock LLM trả lời ~150–200 ms; 500 ms chừa chỗ cho retrieval + mạng mà người dùng vẫn thấy nhanh. Đặt theo p95 để không bị trung bình che các request chậm |
| Error rate `/ask` | < 2 % | Mock LLM tự lỗi ~1%; 2% là ngân sách lỗi (error budget) đủ chịu lỗi upstream ngẫu nhiên nhưng bắt được sự cố thật |
| Accuracy trên golden dataset | ≥ 80 % | Ngưỡng quality gate mặc định của `run_eval.py`; dưới mức này câu trả lời sai quá nhiều để đưa lên production (bản cuối đạt 100%) |

---

## 2. Benchmark hiệu năng (develop, `load_test.py`)

### 2.1 Concurrency vs latency (agent v2, 300 request mỗi mức)

| Concurrency | RPS | p50 (ms) | p95 (ms) | p99 (ms) | Error rate | SLO |
|---|---|---|---|---|---|---|
| 1 | 4.11 | 192.2 | 225.7 | 1715.9 | 1.33 % | ✅ PASS |
| 10 | 35.00 | 193.0 | 314.2 | 1708.2 | 2.67 % | ❌ FAIL (error rate) |
| 50 | 111.57 | 195.0 | 239.0 | 1708.6 | 1.00 % | ✅ PASS |
| 100 | 57.68 | 464.7 | 4281.8 | 4583.3 | 0.33 % | ❌ FAIL (p95) |

Nguồn: `reports/load_v2_c1.json`, `load_v2_c10.json`, `load_v2_c50.json`, `load_v2_c100.json`.

**Nhận xét:** RPS tăng gần tuyến tính từ 1 → 10 → 50 (4.1 → 35 → 111.6 req/s) vì mỗi request vẫn chỉ mất ~190 ms (p50 gần như không đổi): agent chủ yếu ngồi chờ LLM nên phục vụ song song được. Đến 100 concurrency thì **không còn tuyến tính**: RPS tụt còn 57.7, p50 tăng lên 465 ms và p95 lên 4.3 giây. Agent (1 process) đã bão hoà, request phải xếp hàng, thời gian chờ trong hàng cộng vào latency. Muốn chịu 100 người cùng lúc phải scale ngang (thêm instance) hoặc thêm worker. Mức 10 FAIL do error rate 2.67 % (8/300 request lỗi 503 ngẫu nhiên từ mock LLM), cho thấy với mẫu nhỏ vài lỗi ngẫu nhiên đã đủ vượt ngưỡng 2 %.

### 2.2 Tail latency (agent v2, 300 request, concurrency 20)

| `MOCK_SLOW_RATE` | avg (ms) | p95 (ms) | p99 (ms) |
|---|---|---|---|
| 0 | 191.9 | 218.1 | 221.7 |
| 0.03 (mặc định) | 211.0 | 221.1 | 1652.2 |
| 0.1 | 373.1 | 1695.0 | 1709.8 |

Nguồn: `reports/load_v2_slow_0.json`, `load_v2_slow_0.03.json`, `load_v2_slow_0.1.json`.

**Nhận xét:** Với 3 % request chậm, **avg chỉ tăng ~10 %** (192 → 211 ms) và p95 gần như không đổi, nhưng **p99 tăng gấp ~7.5 lần** (222 → 1652 ms). p99 là chỉ số nhạy nhất. Khi tăng lên 10 % request chậm thì cả p95 cũng nhảy lên ~1.7 giây trong khi avg vẫn chỉ 373 ms. Trung bình "pha loãng" vài request rất chậm vào hàng trăm request nhanh, nên nhìn avg sẽ tưởng hệ thống ổn trong khi cứ 100 người có vài người chờ gần 2 giây. Vì vậy SLO phải đặt theo percentile (p95/p99), không theo average.

---

## 3. Benchmark chất lượng (develop, `eval/run_eval.py`)

| Chỉ số | Agent v1 | Agent v2 | Agent v2 (sau khi sửa KB) |
|---|---|---|---|
| Accuracy | 4.3 % (1/23) | 91.3 % (21/23) | 100 % (23/23) |
| Avg tokens / câu | 56.9 | 108.8 | 113.7 |
| Tổng cost (USD) | 0.000401 | 0.000758 | 0.000790 |
| Cost / câu đúng (USD) | 0.00040095 | 0.00003607 | 0.00003436 |
| Quality gate | ❌ FAIL | ✅ PASS | ✅ PASS (`--min-accuracy 1.0`, 0 regression, exit code 0) |

Nguồn: `reports/eval_v1.json`, `eval_v2.json`, `eval_v2_fixed.json`.

**Những câu v2 trả lời sai ban đầu và cách sửa:**

| ID | Keyword bị thiếu | Đã sửa gì |
|---|---|---|
| security-02 | `token`, `hết hạn`, `chữ ký` | Thêm tài liệu khoá `["jwt"]` vào `KNOWLEDGE_BASE`: API key là chuỗi bí mật cố định, không tự hết hạn; JWT là token có chữ ký số, chứa thông tin user và thời điểm hết hạn |
| scaling-03 | `cpu`, `memory`, `custom metrics` | Thêm tài liệu khoá `["hpa", "kubernetes", "autoscal"]`: Kubernetes HPA scale số pod dựa trên CPU, memory hoặc custom metrics như RPS, độ dài hàng đợi |

Chỉ sửa dữ liệu (`develop/utils/mock_llm.py`), không sửa prompt hay đáp án `golden_dataset.jsonl`. Chạy lại với `--baseline reports/eval_v2.json`: 23/23, **0 câu regression**.

**Quality gate trong CI (Exercise 7.3):** `run_eval.py` trả **exit code 1** khi accuracy thấp hơn `--min-accuracy` hoặc có câu bị regression so với `--baseline`. Đã kiểm chứng: chạy v1 với baseline v2 → `❌ FAIL`, `exit code = 1` (`lab14_outputs/p7_gate_v1_vs_v2.txt`); bản v2 đã sửa → `exit code = 0`. Trong GitHub Actions, một bước trả exit code khác 0 làm job fail; đặt job này làm *required status check* của nhánh `main` thì pull request không merge được. Job đề xuất (`.github/workflows/eval.yml`):

```yaml
name: quality-gate
on: [pull_request]
jobs:
  eval:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-python@v5
        with: { python-version: "3.11" }
      - name: Run agent v2 + eval (fail nếu accuracy < 85% → chặn merge)
        working-directory: 06-lab-complete/benchmark-observability/develop
        run: |
          pip install -r requirements.txt
          AGENT_VERSION=v2 MOCK_ERROR_RATE=0 python app.py &
          sleep 3
          python eval/run_eval.py --url http://localhost:8000 --min-accuracy 0.85
```

**Nhận xét về trade-off chất lượng / chi phí / latency giữa v1 và v2:** v2 thêm bước retrieval và nhét tài liệu vào prompt nên **tốn gấp ~1.9 lần token và tiền mỗi câu** (56.9 → 108.8 token, $0.000401 → $0.000758) và chậm hơn một chút (p95 eval 194 → 222 ms). Đổi lại accuracy tăng từ 4.3 % lên 91.3 %. Tính theo **cost / câu đúng**, v2 rẻ hơn **~11 lần** ($0.000401 → $0.000036 mỗi câu trả lời đúng), vì v1 tốn tiền mà gần như toàn trả lời sai. Do đó so hai phiên bản phải dùng cost / câu đúng, không dùng cost / câu. Lưu ý thêm: p95 của lần eval sau khi sửa là 1709 ms chỉ vì 1–2 request ngẫu nhiên chậm trong mẫu 23 câu; đúng như README cảnh báo, eval không dùng để kết luận về latency, latency phải đo bằng load test.

---

## 4. Observability stack (production)

> Chạy bằng `lab14_auto/cp8.sh` trên máy Mac (Docker Compose project `k5-day14-observability`, 2 instance agent, Locust headless 30 user chạy nền suốt thí nghiệm). Log đầy đủ: `lab14_outputs/run_cp8.log`.
>
> **Lỗi của repo đã sửa:** `production/Dockerfile` cài thư viện bằng `pip install --user` dưới HOME `/home/agent`, nhưng runtime đặt HOME của user `agent` là `/app` nên Python không tìm thấy thư viện (`ModuleNotFoundError: uvicorn`, nginx trả 502). Đã thêm `ENV PYTHONUSERBASE=/home/agent/.local` để trỏ đúng thư mục.

### 4.1 Screenshot

- [x] Dashboard Grafana khi đang có tải (thấy rõ Golden Signals): `screenshots/grafana-dashboard.png`
- [x] Một trace chậm trong Jaeger (thấy span nào chiếm thời gian): `screenshots/jaeger-slow-trace.png`
- [x] Một trace lỗi trong Jaeger (có event `exception`): `screenshots/jaeger-error-trace.png`
- [x] Trang Alerts của Prometheus có **2 alert cùng firing** (`AgentHighErrorRate` và `AgentHighLatencyP95`): `screenshots/prometheus-alert-firing.png`

**Golden Signals đọc từ Prometheus (Exercise 7.4)**, 2 instance, 30 user, đo trước khi phá hệ thống (`lab14_outputs/p7_golden_signals.json`):

| Signal | Giá trị |
|---|---|
| Latency /ask | p95 **296.9 ms**, p99 **1866.4 ms**, avg 249.6 ms |
| Traffic | **18.46 req/s** tổng (instance 1: 9.20, instance 2: 9.25, nginx chia đều) |
| Errors | **1.28 %** (lỗi 503 ngẫu nhiên của mock LLM) |
| Saturation / chi phí | token input 1342/s, output 711.5/s, khoảng **$4.26/giờ** |

`/metrics` **không** mở ra ngoài qua nginx: `curl -i http://localhost:8080/metrics` trả `404 Not Found` (`lab14_outputs/p7_metrics_public.txt`). Chỉ Prometheus đọc được `/metrics` qua mạng nội bộ của Docker, nên người ngoài không xem được số liệu nội bộ. `promtool check rules` cho file alert trả `SUCCESS` (`lab14_outputs/p7_promtool.txt`).

### 4.2 Thí nghiệm "phá hệ thống"

Ngưỡng trong `prometheus/alert_rules.yml`: error rate > 5 % trong 1 phút; p95 > 1 s trong 2 phút; `up == 0` trong 30 s; chi phí > $2/giờ trong 2 phút. Thời gian được đo bằng cách hỏi `/api/v1/alerts` của Prometheus 10 giây một lần (`lab14_outputs/p7_chaos_A..E.txt`).

| # | Thay đổi | Alert nào firing | Thời gian từ lúc đổi → firing | Panel nào phản ánh rõ nhất |
|---|---|---|---|---|
| A | `MOCK_ERROR_RATE=0.2` | `AgentHighErrorRate` | **84 s** (lúc đỉnh error rate đo được 21.8 %) | *Error rate*, *Requests/s theo status code* (đường 503 tăng vọt) |
| B | `MOCK_SLOW_RATE=0.3` (giữ error 0.2) | `AgentHighLatencyP95` (+ `AgentHighErrorRate` vẫn firing) | **154 s** (p95 khoảng 1.89 s lúc firing) | *Latency /ask: p50/p95/p99*, *Latency p95* |
| C | `LLM_MODEL=mock-llm-large` | `LLMCostBurnRateHigh` | **153 s** | *Cost burn rate (USD/giờ)*, *LLM cost (1h)*, *Tokens/s* |
| D | `docker pause` 1 instance | `AgentInstanceDown` | **41 s** | *Instances up* (2 → 1) |
| E | `AGENT_VERSION=v1` | **Không có alert mới.** Trong 240 s chỉ thấy `AgentInstanceDown` (còn sót từ D, chưa kịp resolve sau `unpause`) và `LLMCostBurnRateHigh` (đã firing từ trước, xem ghi chú) | không firing | Không panel nào đổi rõ: latency, error, traffic đều bình thường |

Ghi chú khi đọc bảng:
- **`LLMCostBurnRateHigh` đã firing ngay từ baseline** (30 user tốn khoảng $4.26/giờ, vượt ngưỡng $2). Trong B nó tự resolve vì 20 % request lỗi không tốn tiền LLM, rồi firing lại ở C sau 153 s. Ngưỡng $2/giờ quá thấp so với tải test nên alert này "kêu" cả khi không có sự cố. Thực tế phải đặt ngưỡng theo ngân sách và lưu lượng thật, hoặc dùng tỉ lệ so với baseline (ví dụ cost/request tăng gấp đôi).
- Ở B, `AgentHighErrorRate` "firing sau 3 s" chỉ vì nó đã firing sẵn từ A.
- Mỗi lần đổi biến môi trường, `docker compose up -d` tạo lại container agent, nên `AgentInstanceDown` có lúc chuyển sang `pending` vài giây rồi hết (chưa đủ 30 s để firing).

**Thí nghiệm E không làm alert nào firing. Bạn sẽ phát hiện loại sự cố này trong production bằng cách nào?**

v1 vẫn trả HTTP 200 đúng hạn, nhanh và rẻ hơn, nên mọi metric hạ tầng (latency, error, traffic, saturation) đều "xanh". Thứ hỏng là **chất lượng câu trả lời**: theo eval ở mục 3, accuracy của v1 chỉ 4.3 % so với 91.3 % của v2. Loại sự cố này chỉ bắt được bằng tín hiệu chất lượng:
1. **Chặn trước khi deploy:** chạy `run_eval.py` với golden dataset trong CI làm quality gate (exit code 1 khi accuracy thấp hơn ngưỡng hoặc có regression so với baseline), như đã kiểm chứng ở mục 3. Phiên bản v1 đã bị chặn ở bước này.
2. **Giám sát sau khi deploy (online eval):** lấy mẫu một phần nhỏ request thật, chấm bằng LLM-as-judge hoặc đối chiếu tài liệu (groundedness, có trích dẫn tài liệu không), rồi xuất thành metric như `agent_answer_quality_score`. Đặt alert khi điểm trung bình theo `agent_version` giảm mạnh.
3. **Tín hiệu từ người dùng và từ hành vi agent:** tỉ lệ bấm 👎, tỉ lệ hỏi lại; số tài liệu retrieve được mỗi câu (v1 không retrieve, span `agent.retrieve_context` sẽ biến mất); số token trung bình mỗi câu giảm đột ngột (v1 dùng khoảng 57 token so với 109 của v2).
4. **Gắn nhãn `agent_version` vào metric/dashboard** và rollout kiểu canary: so chất lượng giữa phiên bản cũ và mới trên cùng lưu lượng trước khi chuyển 100 %.

### 4.3 Debug bằng trace

Trace được lấy trong cửa sổ cuối cùng (2 instance, cấu hình mặc định, tải nền 30 user), bằng API Jaeger v2 `/api/v3/traces`, sắp theo thời gian giảm dần trong 2747 trace của 2.5 phút gần nhất.

Chọn 1 trace chậm nhất tìm được:

- `trace_id`: `e6d336133296257e413fd6e265425cc9`
- Tổng thời gian: **1933.1 ms** (`POST /ask`, HTTP 200)
- Span chiếm nhiều thời gian nhất: **`chat mock-llm-small`** (**1690.5 ms, 87.5 %**). `agent.retrieve_context` chỉ mất 22.5 ms (1.2 %). Phần còn lại khoảng 219 ms là thời gian request nằm trong `POST /ask` trước khi `agent.run` bắt đầu (chờ event loop / middleware khi đang có tải).
- Dòng log tương ứng (grep theo `trace_id`, `lab14_outputs/p7_trace_logs_selected.txt`):

```json
{"ts": "2026-11-26T15:33:46.623173+00:00", "level": "INFO", "service": "observable-agent", "instance": "488595ac80cf", "event": "llm_call", "trace_id": "e6d336133296257e413fd6e265425cc9", "span_id": "21c516f9e97c51c5", "request_id": "ce8047599d0f", "model": "mock-llm-small", "agent_version": "v2", "input_tokens": 74, "output_tokens": 37, "cost_usd": 3.3e-05, "llm_ms": 1688.3}
{"ts": "2026-11-26T15:33:46.623742+00:00", "level": "INFO", "service": "observable-agent", "instance": "488595ac80cf", "event": "http_request", "trace_id": "e6d336133296257e413fd6e265425cc9", "span_id": "21c516f9e97c51c5", "request_id": "ce8047599d0f", "method": "POST", "route": "/ask", "status": 200, "ms": 1921.5}
```

Kết luận: request chậm vì **LLM chậm** (`llm_ms` 1688 ms khớp với span 1690 ms), không phải vì retrieval hay hạ tầng. Hướng xử lý là đặt timeout và fallback cho lời gọi LLM, hoặc stream câu trả lời.

Trace lỗi (`screenshots/jaeger-error-trace.png`):

- `trace_id`: `25f3ccb203360484da58ea13a8b38db4`, tổng 173.6 ms, HTTP **503**
- Span `chat mock-llm-small` (101.5 ms) có status ERROR. Span `agent.run` có event **`exception`**: `Upstream LLM error: 503 Service Unavailable (mock)`.
- Log tương ứng:

```json
{"ts": "2026-11-26T15:33:18.907900+00:00", "level": "INFO", "service": "observable-agent", "instance": "488595ac80cf", "event": "llm_error", "trace_id": "25f3ccb203360484da58ea13a8b38db4", "span_id": "4ebfc5e20308008d", "request_id": "3bff94b4ece3", "error": "Upstream LLM error: 503 Service Unavailable (mock)"}
{"ts": "2026-11-26T15:33:18.908659+00:00", "level": "INFO", "service": "observable-agent", "instance": "488595ac80cf", "event": "http_request", "trace_id": "25f3ccb203360484da58ea13a8b38db4", "span_id": "4ebfc5e20308008d", "request_id": "3bff94b4ece3", "method": "POST", "route": "/ask", "status": 503, "ms": 173.3}
```

---

## 5. Benchmark scaling (production, Locust headless, 100 users, 2 phút)

Số liệu từ dòng `POST /ask` trong `06-lab-complete/benchmark-observability/production/benchmark-results/scale_1_stats.csv` và `scale_3_stats.csv`.

| Số instance | RPS | p50 (ms) | p95 (ms) | p99 (ms) | Failures |
|---|---|---|---|---|---|
| 1 | 53.64 | 210 | 1600 | 4100 | 63 / 6376 (0.99 %) |
| 3 | 59.76 | 200 | 250 | 1700 | 54 / 7084 (0.76 %) |

**Giải thích kết quả:** Scale từ 1 lên 3 instance **cải thiện rất rõ phần đuôi**: p95 giảm từ 1600 xuống 250 ms (khoảng 6.4 lần), p99 từ 4100 xuống 1700 ms. p50 gần như không đổi (210 → 200 ms) vì một request bình thường vẫn mất chừng đó thời gian chờ LLM. RPS chỉ tăng khoảng 11 % (53.6 → 59.8) vì Locust là tải "vòng kín": 100 user, mỗi user đợi trả lời xong rồi nghỉ một chút mới gửi tiếp, nên lưu lượng bị giới hạn bởi số user chứ không bởi server.

Nút thắt khi chạy **1 instance** là chính process agent đó (1 process uvicorn): 100 user dồn vào một chỗ, request phải xếp hàng, thời gian xếp hàng cộng vào latency nên p95/p99 vọt lên vài giây (giống hiện tượng ở mục 2.1 với concurrency 100). Với **3 instance**, nginx chia tải ra 3 nơi, hàng đợi gần như biến mất. p99 1700 ms còn lại là do **mock LLM cố tình chậm** ở một phần nhỏ request (đúng như trace chậm ở mục 4.3: span LLM khoảng 1.69 s). Thêm instance không sửa được phần này; muốn giảm phải xử lý phía LLM (timeout, retry sang model khác, cache, streaming). Tỉ lệ lỗi (khoảng 1 %) là lỗi 503 ngẫu nhiên của mock LLM, không phụ thuộc số instance.

---

## 6. Kết luận

- 3 điều bạn học được về benchmark & observability:
  1. **Phải nhìn percentile, không nhìn average.** Chỉ 3 % request chậm đã đẩy p99 lên gấp 7.5 lần trong khi avg chỉ tăng khoảng 10 %. Scale 3 instance làm p95 giảm 6 lần nhưng p50 không đổi. SLO, alert và so sánh trước/sau đều phải dựa trên p95/p99.
  2. **Ba trụ cột phải nối được với nhau qua `trace_id`.** Dashboard cho biết *có* chuyện (p95 tăng, error tăng), trace cho biết chuyện xảy ra *ở đâu* (87.5 % thời gian nằm ở span LLM), log cho biết *chi tiết* (`llm_ms`, token, cost, lỗi 503). Thiếu một mắt xích là phải đoán.
  3. **Metric hạ tầng không bắt được lỗi chất lượng của AI.** Thí nghiệm E (quay về v1) không làm alert nào kêu dù câu trả lời gần như sai hết. Với agent AI phải có eval (golden dataset + quality gate trong CI) và đo chất lượng online. Ngoài ra alert phải chỉnh ngưỡng theo thực tế: `LLMCostBurnRateHigh` firing cả lúc bình thường là alert gây "nhờn".
- Nếu đưa agent này lên production thật, bạn sẽ thêm metric / alert nào nữa?
  - **Chất lượng:** `agent_answer_quality_score` (online eval lấy mẫu), tỉ lệ 👎 của người dùng, số tài liệu retrieve được mỗi câu. Alert khi điểm theo `agent_version` giảm so với phiên bản trước.
  - **Chi phí:** cost/request và cost theo `agent_version`/model; alert khi cost/request tăng gấp 2 lần so với baseline 1 giờ trước, thay vì ngưỡng cứng $2/giờ; alert khi gần chạm ngân sách ngày (đã có cost guard ở Part 6).
  - **LLM upstream:** latency và tỉ lệ lỗi riêng của lời gọi LLM theo model/provider, số lần retry/timeout; alert khi lỗi upstream > 5 % để phân biệt "agent lỗi" với "nhà cung cấp LLM lỗi".
  - **Saturation và an toàn:** số request đang xử lý, độ dài hàng đợi, CPU/RAM mỗi instance (để autoscale), số request bị 429 (rate limit) và 401; alert **SLO burn rate** đa cửa sổ (1 giờ + 6 giờ) thay cho ngưỡng tức thời để giảm báo động giả.
  - **Health:** Redis down (`/ready` trả 503), số instance up < 2 (mất dự phòng), chứng chỉ TLS sắp hết hạn trên Railway.
