#!/bin/bash
# CP6: kiểm tra agent đã deploy. Cách chạy:
#   bash lab14_auto/cp6_railway_check.sh "https://xxxx.up.railway.app" "AGENT_API_KEY-bạn-đặt-trên-Railway"
source "$(dirname "$0")/common.sh"
BASE="${1%/}"; KEY="$2"
[ -z "$BASE" ] || [ -z "$KEY" ] && { echo "Cách dùng: bash lab14_auto/cp6_railway_check.sh <URL> <AGENT_API_KEY>"; exit 1; }
J='Content-Type: application/json'
{ echo "\$ BASE=$BASE"
  echo -n '/health          -> '; curl -sS -o /dev/null -w '%{http_code}\n' "$BASE/health"
  echo -n '/ready           -> '; curl -sS -o /dev/null -w '%{http_code}\n' "$BASE/ready"
  echo -n '/ask (không key) -> '; curl -sS -o /dev/null -w '%{http_code}\n' -X POST "$BASE/ask" -H "$J" -d '{"question":"Hello"}'
  echo -n '/ask (có key)    -> '; curl -sS -o /dev/null -w '%{http_code}\n' -X POST "$BASE/ask" -H "$J" -H "X-API-Key: $KEY" -d '{"question":"Hello"}'
} | tee "$OUT/p3_railway_check.txt"
echo "$BASE" > "$OUT/p3_public_url.txt"
cd "$REPO/06-lab-complete" && python check_production_ready.py --static-only --public-url "$BASE" 2>&1 | grep -E "Public URL|Result" | tee "$OUT/p3_public_url_check.txt"
echo; echo "Mong đợi: 200, 200, 401, 200. Chụp màn hình Terminal này lưu thành screenshots/test.png, rồi nhắn mình: xong cp6"
