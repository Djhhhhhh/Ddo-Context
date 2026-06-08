#!/bin/sh
# init_state.sh — 初始化 .ddo/ 目录与最小 state.json 占位
#
# 在仓库根目录执行。会：
#   1. 确保 .ddo/ 目录存在
#   2. 写一个 initialized=false 的 state.json 占位
#      （正式翻为 true 由 update_state.sh 完成）
#
# 不依赖 jq、node、python；纯 sh + heredoc。

set -eu

mkdir -p .ddo

now="$(date -u +"%Y-%m-%dT%H:%M:%SZ")"

cat > .ddo/state.json <<EOF
{
  "initialized": false,
  "knowledge_version": 1,
  "last_update_time": "$now",
  "full_scan_count": 0,
  "knowledge_update_count": 0
}
EOF

echo "Initialized .ddo/state.json"
