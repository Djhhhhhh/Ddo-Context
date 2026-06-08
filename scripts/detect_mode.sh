#!/bin/sh
# detect_mode.sh — 决定本次调用进入 FULL_SCAN 还是 KNOWLEDGE_UPDATE
#
# 用法：detect_mode.sh [--force]
#   --force  强制 FULL_SCAN（用户传 /ddo-context init 时使用）
#
# 在仓库根目录执行（cwd = repo root）。
# 输出（stdout 一行）："FULL_SCAN" 或 "KNOWLEDGE_UPDATE"

set -eu

state_file=".ddo/state.json"

if [ "${1:-}" = "--force" ]; then
  echo "FULL_SCAN"
  exit 0
fi

if [ ! -f "$state_file" ]; then
  echo "FULL_SCAN"
  exit 0
fi

if [ ! -f ".ddo/knowledge.json" ]; then
  echo "FULL_SCAN"
  exit 0
fi

# state.json 中 initialized 必须为 true（用最朴素的 grep，避免依赖 jq）
if grep -q '"initialized"[[:space:]]*:[[:space:]]*true' "$state_file"; then
  echo "KNOWLEDGE_UPDATE"
else
  echo "FULL_SCAN"
fi
