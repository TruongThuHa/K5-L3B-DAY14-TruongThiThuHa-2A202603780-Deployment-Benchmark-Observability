#!/bin/bash
# Hàm dùng chung cho các script Lab 14 (chạy trên macOS, bash 3.2)
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="$REPO/lab14_outputs"
mkdir -p "$OUT" "$REPO/screenshots" "$REPO/reports" "$REPO/benchmark-results"

if [ ! -f "$REPO/.venv/bin/activate" ]; then
  PYBIN=""
  for c in python3.11 python3.12 python3.13 python3; do
    if command -v "$c" >/dev/null 2>&1 && "$c" -c 'import sys; sys.exit(0 if sys.version_info >= (3, 11) else 1)'; then PYBIN="$c"; break; fi
  done
  if [ -z "$PYBIN" ]; then
    echo "❌ Chưa có Python 3.11+. Cài theo bước 0.4 trong hướng dẫn (python.org → Python 3.11), rồi chạy lại."; exit 1
  fi
  echo "⏳ Tạo môi trường .venv bằng $PYBIN ..."
  "$PYBIN" -m venv "$REPO/.venv" || exit 1
fi
# shellcheck disable=SC1091
source "$REPO/.venv/bin/activate"
python -m pip install -q --upgrade pip >/dev/null 2>&1

section() { echo; echo "════════ $* ════════"; }
ok()   { echo "✅ $*"; }
warn() { echo "⚠️  $*"; }

need_docker() {
  if ! docker info >/dev/null 2>&1; then
    echo "❌ Docker chưa chạy. Mở app Docker Desktop, chờ 'Engine running' rồi chạy lại lệnh này."; exit 1
  fi
}

# kill mọi process đang nghe trên một cổng
free_port() {
  local pids; pids=$(lsof -ti tcp:"$1" 2>/dev/null)
  [ -n "$pids" ] && kill $pids 2>/dev/null && sleep 1
  pids=$(lsof -ti tcp:"$1" 2>/dev/null); [ -n "$pids" ] && kill -9 $pids 2>/dev/null
  return 0
}

# chờ URL trả 2xx/3xx/4xx (server đã lên), tối đa $2 giây
wait_http() {
  local url="$1" max="${2:-40}" i=0
  while [ $i -lt "$max" ]; do
    code=$(curl -s -o /dev/null -w '%{http_code}' "$url" 2>/dev/null)
    case "$code" in 2*|3*|4*) return 0;; esac
    sleep 1; i=$((i+1))
  done
  warn "Hết $max giây mà $url chưa trả lời"; return 1
}

pip_install() { pip install -q -r "$1" 2>&1 | grep -v "already satisfied" | tail -3; }
