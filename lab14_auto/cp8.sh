#!/bin/bash
# CP8: Part 7 bước 2 — stack Prometheus/Grafana/Jaeger/Locust, scaling, trace, alert + phá hệ thống
# Chạy khoảng 35–45 phút. Để Mac cắm sạc, không cho máy ngủ. Script dừng 4 lần để bạn chụp ảnh.
source "$(dirname "$0")/common.sh"
need_docker
P=k5-day14-observability
PROD="$REPO/06-lab-complete/benchmark-observability/production"
H="$REPO/lab14_auto/obs_helper.py"
cd "$PROD"
dc() { docker compose -p "$P" "$@"; }
set_env() { python - "$1" "$2" <<'PY'
import sys, re
k, v = sys.argv[1], sys.argv[2]
s = open(".env").read()
s = re.sub(rf"^{k}=.*$", f"{k}={v}", s, flags=re.M) if re.search(rf"^{k}=", s, re.M) else s + f"\n{k}={v}\n"
open(".env", "w").write(s)
PY
}
shot() {  # $1 = URL, $2 = tên file ảnh
  open "$1"
  echo; echo "📸 Trình duyệt vừa mở: $1"
  echo "   Chờ trang hiện đủ (vài giây), rồi quay lại đây bấm Enter."
  read -r _
  echo "   Con trỏ chuột sẽ thành hình máy ảnh → bấm vào CỬA SỔ TRÌNH DUYỆT để chụp."
  screencapture -i -W -o "$REPO/screenshots/$2"
  if [ -s "$REPO/screenshots/$2" ]; then ok "Đã lưu screenshots/$2"
  else warn "Chưa có ảnh. Tự chụp bằng Cmd+Shift+4 → Space → bấm cửa sổ, đổi tên thành $2, kéo vào thư mục screenshots"; fi
}
reset_env() { cp .env.example .env; }
wait_claude() {  # $1 = tên mốc. Claude chụp ảnh qua trình duyệt rồi tạo file CP8_GO_$1 để chạy tiếp (tối đa 15 phút)
  rm -f "$OUT/CP8_GO_$1" 2>/dev/null; date +%s > "$OUT/CP8_WAIT_$1"
  echo "⏸  Đang chờ Claude chụp ảnh ($1)... (tự chạy tiếp sau tối đa 15 phút)"
  local i=0; while [ ! -f "$OUT/CP8_GO_$1" ] && [ $i -lt 90 ]; do sleep 10; i=$((i+1)); done
  echo "▶️  Chạy tiếp"
}

section "Bật stack (1 agent)"
reset_env
docker rm -f "${P}-bgload" >/dev/null 2>&1; dc down -v --remove-orphans >/dev/null 2>&1
rm -f "$OUT"/CP8_* 2>/dev/null
dc up -d --build --scale agent=1
wait_http http://localhost:8080/health 120 || { echo "❌ Agent không lên. Xem: docker compose -p $P logs agent"; dc logs --tail 30 agent; exit 1; }; wait_http http://localhost:9090/-/ready 60; wait_http http://localhost:16686/ 60

section "Benchmark scaling: 1 instance (2 phút)"
dc run --rm locust -f /mnt/locust/locustfile.py --host http://nginx --headless -u 100 -r 10 -t 2m --csv /mnt/results/scale_1 2>&1 | tail -25 | tee "$OUT/p7_scale_1.txt"
section "Benchmark scaling: 3 instance (2 phút)"
dc up -d --scale agent=3; sleep 20
dc run --rm locust -f /mnt/locust/locustfile.py --host http://nginx --headless -u 100 -r 10 -t 2m --csv /mnt/results/scale_3 2>&1 | tail -25 | tee "$OUT/p7_scale_3.txt"

section "Tạo tải nền 30 user (chạy suốt phần còn lại)"
dc up -d            # về 2 agent như cấu hình gốc
sleep 15
docker rm -f "${P}-bgload" >/dev/null 2>&1; dc run -d --rm --name "${P}-bgload" locust -f /mnt/locust/locustfile.py --host http://nginx --headless -u 30 -r 5 -t 90m >/dev/null
echo "Chờ 2 phút cho dashboard có dữ liệu..."; sleep 120

section "Exercise 7.4 · Golden Signals"
python "$H" golden | tee "$OUT/p7_golden_signals.json"
{ echo '$ curl -i http://localhost:8080/metrics'; curl -s -i http://localhost:8080/metrics | head -5; } | tee "$OUT/p7_metrics_public.txt"

section "Exercise 7.5 · Trace chậm + trace lỗi"
python "$H" traces | tee "$OUT/p7_traces.json"
SLOW=$(python -c "import json; print(json.load(open('$OUT/p7_traces.json'))['slow']['trace_id'])")
ERR=$(python -c "import json; e=json.load(open('$OUT/p7_traces.json'))['error']; print(e['trace_id'] if e else '')")
{ echo "\$ docker compose logs agent | grep $SLOW"; dc logs --no-log-prefix agent 2>&1 | grep "$SLOW" | head -3
  echo; echo "\$ docker compose logs agent | grep llm_error | head -3"; dc logs --no-log-prefix agent 2>&1 | grep llm_error | head -3
  [ -n "$ERR" ] && { echo; echo "\$ docker compose logs agent | grep $ERR"; dc logs --no-log-prefix agent 2>&1 | grep "$ERR" | head -3; }
} | tee "$OUT/p7_trace_logs.txt"

section "Exercise 7.6 · Unit test alert rules"
docker run --rm -v "$PROD/prometheus:/p" --entrypoint promtool prom/prometheus:v3.16.0 test rules /p/alert_rules_test.yml 2>&1 | tee "$OUT/p7_promtool.txt"

section "Thí nghiệm A · MOCK_ERROR_RATE=0.2"
set_env MOCK_ERROR_RATE 0.2; T0=$(date +%s); dc up -d
python "$H" wait AgentHighErrorRate 480 "$T0" | tee "$OUT/p7_chaos_A.txt"

section "Thí nghiệm B · thêm MOCK_SLOW_RATE=0.3 (giữ A) → 2 alert cùng firing"
set_env MOCK_SLOW_RATE 0.3; T0=$(date +%s); dc up -d
python "$H" wait AgentHighErrorRate,AgentHighLatencyP95 600 "$T0" | tee "$OUT/p7_chaos_B.txt"
wait_claude ALERTS

section "Thí nghiệm C · LLM_MODEL=mock-llm-large"
reset_env; set_env LLM_MODEL mock-llm-large; T0=$(date +%s); dc up -d
python "$H" wait LLMCostBurnRateHigh 720 "$T0" | tee "$OUT/p7_chaos_C.txt"

section "Thí nghiệm D · docker pause 1 instance"
reset_env; dc up -d; sleep 60
AG=$(dc ps -q agent | head -1); AGNAME=$(docker inspect -f '{{.Name}}' "$AG" | tr -d /)
echo "Pause $AGNAME"; T0=$(date +%s); docker pause "$AG" >/dev/null
python "$H" wait AgentInstanceDown 300 "$T0" | tee "$OUT/p7_chaos_D.txt"
docker unpause "$AG" >/dev/null; echo "container: $AGNAME" >> "$OUT/p7_chaos_D.txt"

section "Thí nghiệm E · AGENT_VERSION=v1 (theo dõi 4 phút)"
set_env AGENT_VERSION v1; dc up -d
python "$H" none 240 | tee "$OUT/p7_chaos_E.txt"

section "Trả cấu hình, chờ chụp Grafana/Jaeger, dừng tải, chép CSV, dọn stack"
reset_env; dc up -d
echo "Chờ 2 phút cho dashboard ổn định..."; sleep 120
wait_claude FINAL
docker rm -f "${P}-bgload" >/dev/null 2>&1
cp -r "$PROD/benchmark-results/." "$REPO/benchmark-results/"
ls "$REPO/benchmark-results" "$REPO/screenshots"
dc down -v
section "XONG CP8"; echo "Quay lại chat, nhắn mình: xong cp8"
