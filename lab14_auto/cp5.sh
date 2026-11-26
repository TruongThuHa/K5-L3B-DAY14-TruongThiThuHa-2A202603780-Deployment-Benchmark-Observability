#!/bin/bash
# CP5: Part 6 — chạy script chấm đầy đủ (cần Docker) và thử stack agent + redis
source "$(dirname "$0")/common.sh"
need_docker
cd "$REPO/06-lab-complete" && pip_install requirements.txt

section "Thử docker compose (agent + redis)"
[ -f .env ] || echo "AGENT_API_KEY=dev-key" > .env
docker compose -p k5-day14-final up -d --build
wait_http http://localhost:8000/health 60
{ echo '$ curl /health'; curl -s http://localhost:8000/health; echo
  echo '$ curl /ready';  curl -s http://localhost:8000/ready; echo
  echo '$ curl -i /ask (X-API-Key: dev-key)'
  curl -s -i -X POST http://localhost:8000/ask -H "X-API-Key: dev-key" -H 'Content-Type: application/json' -d '{"question": "What is deployment?"}'; echo
  echo '$ docker compose logs agent | tail -5'; docker compose -p k5-day14-final logs agent 2>&1 | tail -5
} | tee "$OUT/p6_compose.txt"
docker compose -p k5-day14-final down

section "Script chấm: python check_production_ready.py (bản đầy đủ)"
python check_production_ready.py 2>&1 | tee "$OUT/p6_check_production_ready.txt"
true
