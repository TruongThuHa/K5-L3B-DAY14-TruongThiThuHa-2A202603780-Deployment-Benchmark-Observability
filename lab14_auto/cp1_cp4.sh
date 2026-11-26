#!/bin/bash
# CP1–CP4: chạy Part 1, 2, 4, 5 và lưu output thật vào lab14_outputs/
source "$(dirname "$0")/common.sh"
need_docker
J='Content-Type: application/json'

# ───────────── Part 1 ─────────────
section "Part 1 · develop"
free_port 8000
cd "$REPO/01-localhost-vs-production/develop" && pip_install requirements.txt
python app.py > "$OUT/p1_develop_server.log" 2>&1 &
wait_http http://localhost:8000/
curl -s -X POST "http://localhost:8000/ask?question=Hello" | tee "$OUT/p1_develop_ask.txt"; echo
free_port 8000

section "Part 1 · production"
cd "$REPO/01-localhost-vs-production/production" && pip_install requirements.txt
[ -f .env ] || cp .env.example .env
python app.py > "$OUT/p1_production_server.log" 2>&1 &
wait_http http://localhost:8000/health
{ echo '$ curl /health'; curl -s http://localhost:8000/health; echo
  echo '$ curl /ready';  curl -s http://localhost:8000/ready; echo
  echo '$ curl -X POST /ask (JSON)'; curl -s -X POST http://localhost:8000/ask -H "$J" -d '{"question": "Hello"}'; echo
} | tee "$OUT/p1_production_calls.txt"
free_port 8000

# ───────────── Part 2 ─────────────
section "Part 2 · build image develop + production"
cd "$REPO"
docker build -q -f 02-docker/develop/Dockerfile -t my-agent:develop . && ok "build my-agent:develop"
docker build -q -f 02-docker/production/Dockerfile -t my-agent:advanced . && ok "build my-agent:advanced"
docker rm -f p2dev >/dev/null 2>&1
docker run -d --name p2dev -p 8000:8000 my-agent:develop >/dev/null
wait_http http://localhost:8000/
curl -s -X POST "http://localhost:8000/ask?question=What%20is%20Docker" | tee "$OUT/p2_container_ask.txt"; echo
docker rm -f p2dev >/dev/null
{ echo '$ docker images | grep my-agent'; docker images | grep my-agent
  dev=$(docker image inspect -f '{{.Size}}' my-agent:develop)
  adv=$(docker image inspect -f '{{.Size}}' my-agent:advanced)
  python - "$dev" "$adv" <<'PY'
import sys
d, a = int(sys.argv[1]) / 1e6, int(sys.argv[2]) / 1e6
print(f"develop  = {d:.0f} MB\nadvanced = {a:.0f} MB\ngiảm     = {(d - a) / d * 100:.1f} %")
PY
} | tee "$OUT/p2_image_sizes.txt"

section "Part 2 · docker compose stack (nginx + agent + redis + qdrant)"
cd "$REPO/02-docker/production" && touch .env.local
docker compose -p k5-day14-docker up -d --build
wait_http http://localhost/health 90
{ echo '$ docker compose ps'; docker compose -p k5-day14-docker ps --format 'table {{.Service}}\t{{.Status}}\t{{.Ports}}'
  echo; echo '$ curl http://localhost/health'; curl -s http://localhost/health; echo
  echo '$ curl -X POST http://localhost/ask'; curl -s -X POST http://localhost/ask -H "$J" -d '{"question": "Explain microservices"}'; echo
} | tee "$OUT/p2_compose.txt"
docker compose -p k5-day14-docker down

# ───────────── Part 4 ─────────────
section "Part 4 · API key (develop)"
free_port 8000
cd "$REPO/04-api-gateway/develop" && pip_install requirements.txt
AGENT_API_KEY=secret-key-123 python app.py > "$OUT/p4_develop_server.log" 2>&1 &
wait_http http://localhost:8000/health
{ echo '$ curl -i /ask (không có key)'; curl -s -i -X POST http://localhost:8000/ask -H "$J" -d '{"question": "Hello"}'; echo; echo
  echo '$ curl -i /ask (X-API-Key: secret-key-123)'; curl -s -i -X POST http://localhost:8000/ask -H "X-API-Key: secret-key-123" -H "$J" -d '{"question": "Hello"}'; echo
} | tee "$OUT/p4_apikey.txt"
free_port 8000

section "Part 4 · JWT + rate limit (production)"
cd "$REPO/04-api-gateway/production" && pip_install requirements.txt
python app.py > "$OUT/p4_production_server.log" 2>&1 &
wait_http http://localhost:8000/health
TOKEN=$(curl -s -X POST http://localhost:8000/auth/token -H "$J" -d '{"username": "student", "password": "demo123"}' | python -c "import sys,json; print(json.load(sys.stdin)['access_token'])")
{ echo '$ POST /auth/token (student/demo123) -> token: '"${TOKEN:0:12}"'...(đã che)'
  echo '$ curl -i /ask -H "Authorization: Bearer <token>"'
  curl -s -i -X POST http://localhost:8000/ask -H "Authorization: Bearer $TOKEN" -H "$J" -d '{"question": "Explain JWT"}'; echo
} | tee "$OUT/p4_jwt.txt"
{ for i in $(seq 1 15); do
    curl -s -o /dev/null -w "Request $i -> %{http_code}\n" -X POST http://localhost:8000/ask -H "Authorization: Bearer $TOKEN" -H "$J" -d "{\"question\": \"Test $i\"}"
  done
  echo; echo '$ curl -i (sau khi vượt giới hạn)'
  curl -s -i -X POST http://localhost:8000/ask -H "Authorization: Bearer $TOKEN" -H "$J" -d '{"question": "one more"}'; echo
} | tee "$OUT/p4_ratelimit.txt"
free_port 8000

# ───────────── Part 5 ─────────────
section "Part 5 · health/ready + graceful shutdown (develop)"
cd "$REPO/05-scaling-reliability/develop" && pip_install requirements.txt
python app.py > "$OUT/p5_develop_server.log" 2>&1 &
wait_http http://localhost:8000/health
{ echo '$ curl /health'; curl -s http://localhost:8000/health; echo
  echo '$ curl /ready'; curl -s http://localhost:8000/ready; echo; } | tee "$OUT/p5_health_ready.txt"
free_port 8000
python app.py > "$OUT/p5_graceful_server.log" 2>&1 &
PID=$!
wait_http http://localhost:8000/health
curl -s -X POST "http://localhost:8000/ask?question=Long%20task" > "$OUT/p5_graceful_response.txt" &
CURL=$!
sleep 0.05; kill -TERM $PID; wait $CURL; wait $PID 2>/dev/null
{ echo "Response của request đang chạy khi gửi SIGTERM:"; cat "$OUT/p5_graceful_response.txt"; echo
  echo; echo "Log server:"; tail -15 "$OUT/p5_graceful_server.log"; } | tee "$OUT/p5_graceful.txt"
free_port 8000

section "Part 5 · 3 instance + Redis + Nginx (production)"
cd "$REPO/05-scaling-reliability/production" && touch .env.local
docker compose -p k5-day14-scaling up -d --build --scale agent=3
wait_http http://localhost:8080/health 90
{ echo '$ docker compose ps'; docker compose -p k5-day14-scaling ps --format 'table {{.Name}}\t{{.Status}}'
  echo; echo '$ python test_stateless.py'; python test_stateless.py
  echo; echo '$ docker compose logs agent | tail -20'; docker compose -p k5-day14-scaling logs agent 2>&1 | tail -20
} | tee "$OUT/p5_stateless.txt"
docker compose -p k5-day14-scaling down

section "XONG CP1–CP4"
echo "Output đã lưu trong lab14_outputs/."
