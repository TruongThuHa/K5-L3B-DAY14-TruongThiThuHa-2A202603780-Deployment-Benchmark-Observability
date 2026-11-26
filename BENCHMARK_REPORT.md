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

### 4.1 Screenshot

- [ ] Dashboard Grafana khi đang có tải (thấy rõ Golden Signals)
- [ ] Một trace chậm trong Jaeger (thấy span nào chiếm thời gian)
- [ ] Một trace lỗi trong Jaeger (có event `exception`)
- [ ] Trang Alerts của Prometheus với ít nhất 1 alert đang **firing**

### 4.2 Thí nghiệm "phá hệ thống"

| # | Thay đổi | Alert nào firing | Thời gian từ lúc đổi → firing | Panel nào phản ánh rõ nhất |
|---|---|---|---|---|
| A | `MOCK_ERROR_RATE=0.2` | | | |
| B | `MOCK_SLOW_RATE=0.3` | | | |
| C | `LLM_MODEL=mock-llm-large` | | | |
| D | `docker pause` 1 instance | | | |
| E | `AGENT_VERSION=v1` | | | |

**Thí nghiệm E không làm alert nào firing. Bạn sẽ phát hiện loại sự cố này trong production bằng cách nào?**

...

### 4.3 Debug bằng trace

Chọn 1 trace chậm nhất bạn tìm được:

- `trace_id`: ...
- Tổng thời gian: ... ms
- Span chiếm nhiều thời gian nhất: ... (... ms, ...%)
- Dòng log tương ứng (grep theo `trace_id`):

```json

```

---

## 5. Benchmark scaling (production, Locust headless, 100 users, 2 phút)

| Số instance | RPS | p50 (ms) | p95 (ms) | p99 (ms) | Failures |
|---|---|---|---|---|---|
| 1 | | | | | |
| 3 | | | | | |

**Giải thích kết quả:** Scale có cải thiện p95 không? Nút thắt nằm ở đâu?

...

---

## 6. Kết luận

- 3 điều bạn học được về benchmark & observability:
  1. ...
  2. ...
  3. ...
- Nếu đưa agent này lên production thật, bạn sẽ thêm metric / alert nào nữa?

...
