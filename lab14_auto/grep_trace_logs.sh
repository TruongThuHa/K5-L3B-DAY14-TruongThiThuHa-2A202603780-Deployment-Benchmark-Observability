#!/usr/bin/env bash
# Dùng: bash lab14_auto/grep_trace_logs.sh <trace_id_cham> <trace_id_loi>
# Grep log JSON của agent theo trace_id rồi ghi vào lab14_outputs/p7_trace_logs_selected.txt
set -u
cd "$(dirname "$0")/.."
OUT=lab14_outputs/p7_trace_logs_selected.txt
: > "$OUT"
for id in "$@"; do
  echo "### trace_id=$id" >> "$OUT"
  for c in $(docker ps --format '{{.Names}}' | grep -E 'k5-day14-observability-agent'); do
    docker logs "$c" 2>&1 | grep "$id" >> "$OUT"
  done
done
cat "$OUT"
echo "✅ Đã ghi $OUT"
