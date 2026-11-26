#!/bin/bash
# Chạy liền CP1–CP5 và CP7 (khoảng 20–30 phút). Cần Docker Desktop đang chạy.
D="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$D/../lab14_outputs"
{ bash "$D/cp1_cp4.sh"; bash "$D/cp5.sh"; bash "$D/cp7.sh"; } 2>&1 | tee "$D/../lab14_outputs/run_cp1_to_cp7.log"
echo; echo "🎉 XONG. Quay lại chat, nhắn mình: xong phần 1"
