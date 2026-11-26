#!/bin/bash
# CP7: Part 7 bước 1 — load test, tail latency, eval v1/v2, sửa KNOWLEDGE_BASE, quality gate
source "$(dirname "$0")/common.sh"
DEV="$REPO/06-lab-complete/benchmark-observability/develop"
cd "$DEV" && pip_install requirements.txt && mkdir -p reports

start_v1() { free_port 8001; AGENT_VERSION=v1 PORT=8001 python app.py > "$OUT/p7_v1_server.log" 2>&1 & wait_http http://localhost:8001/health; }
start_v2() { free_port 8002; env "$@" AGENT_VERSION=v2 PORT=8002 python app.py > "$OUT/p7_v2_server.log" 2>&1 & wait_http http://localhost:8002/health; }

section "Bật agent v1 (8001) và v2 (8002)"
start_v1; start_v2

section "Exercise 7.1 · /metrics"
{ curl -s -X POST http://localhost:8002/ask -H 'Content-Type: application/json' -d '{"question": "Prometheus thu thập metrics như thế nào?"}'; echo; echo
  curl -s http://localhost:8002/metrics | grep -v "^#" | grep -E "http_requests_total|agent_in_flight|http_request_duration_seconds_(bucket|count|sum)|llm_|agent_info" | head -40
} | tee "$OUT/p7_metrics.txt"

section "Exercise 7.2 · load test 4 mức concurrency"
for c in 1 10 50 100; do
  python load_test.py --url http://localhost:8002 --requests 300 --concurrency "$c" --out "reports/load_v2_c${c}.json" | tee "$OUT/p7_load_c${c}.txt"
done

section "Exercise 7.2 · tail latency (MOCK_SLOW_RATE)"
for s in 0 0.03 0.1; do
  start_v2 MOCK_SLOW_RATE="$s"
  python load_test.py --url http://localhost:8002 --requests 300 --concurrency 20 --out "reports/load_v2_slow_${s}.json" | tee "$OUT/p7_slow_${s}.txt"
done
start_v2

section "Exercise 7.3 · eval v1 và v2"
python eval/run_eval.py --url http://localhost:8001 --out reports/eval_v1.json | tee "$OUT/p7_eval_v1.txt"
python eval/run_eval.py --url http://localhost:8002 --out reports/eval_v2.json --baseline reports/eval_v1.json | tee "$OUT/p7_eval_v2.txt"
python -c "import json; d=json.load(open('reports/eval_v2.json')); [print(r['id'], 'thiếu:', r['missing_keywords']) for r in d['results'] if not r['passed']]" | tee "$OUT/p7_eval_v2_failed.txt"

section "Exercise 7.3 · sửa KNOWLEDGE_BASE rồi bật lại v2"
python "$REPO/lab14_auto/apply_kb_fix.py" utils/mock_llm.py
start_v2
python eval/run_eval.py --url http://localhost:8002 --min-accuracy 1.0 --baseline reports/eval_v2.json --out reports/eval_v2_fixed.json | tee "$OUT/p7_eval_v2_fixed.txt"
echo "exit code = ${PIPESTATUS[0]}" | tee -a "$OUT/p7_eval_v2_fixed.txt"

section "Quality gate chặn bản tệ: v1 so với baseline v2"
python eval/run_eval.py --url http://localhost:8001 --baseline reports/eval_v2.json | tee "$OUT/p7_gate_v1_vs_v2.txt"
echo "exit code = ${PIPESTATUS[0]}" | tee -a "$OUT/p7_gate_v1_vs_v2.txt"

free_port 8001; free_port 8002
cp -r reports/. "$REPO/reports/"
section "XONG CP7"; ls "$REPO/reports"
true
