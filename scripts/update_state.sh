#!/bin/sh
# update_state.sh — 在一次完整流程结束后更新 state.json
#
# 用法：update_state.sh full_scan
#       update_state.sh knowledge_update
#
# 在仓库根目录执行。会：
#   1. 把 initialized 翻为 true
#   2. 让对应计数器自增
#   3. 刷新 last_update_time
#
# 实现方式：读出旧 state -> 用 sh 运算 -> heredoc 重写。
# 不依赖 jq；用 grep + sed 提取整数计数。

set -eu

mode="${1:-}"
if [ "$mode" != "full_scan" ] && [ "$mode" != "knowledge_update" ]; then
  echo "usage: update_state.sh full_scan|knowledge_update" >&2
  exit 2
fi

state_file=".ddo/state.json"
if [ ! -f "$state_file" ]; then
  echo "error: $state_file not found; run init_state.sh first" >&2
  exit 1
fi

# 提取整数字段值，兼容 BSD/GNU sed
extract_int() {
  key="$1"
  grep -E "\"$key\"[[:space:]]*:[[:space:]]*[0-9]+" "$state_file" \
    | sed -E "s/.*\"$key\"[[:space:]]*:[[:space:]]*([0-9]+).*/\1/"
}

full_scan_count="$(extract_int full_scan_count)"
knowledge_update_count="$(extract_int knowledge_update_count)"
knowledge_version="$(extract_int knowledge_version)"

# 兜底：若提取失败则置 0/1
[ -z "$full_scan_count" ] && full_scan_count=0
[ -z "$knowledge_update_count" ] && knowledge_update_count=0
[ -z "$knowledge_version" ] && knowledge_version=1

if [ "$mode" = "full_scan" ]; then
  full_scan_count=$((full_scan_count + 1))
else
  knowledge_update_count=$((knowledge_update_count + 1))
fi

now="$(date -u +"%Y-%m-%dT%H:%M:%SZ")"

cat > "$state_file" <<EOF
{
  "initialized": true,
  "knowledge_version": $knowledge_version,
  "last_update_time": "$now",
  "full_scan_count": $full_scan_count,
  "knowledge_update_count": $knowledge_update_count
}
EOF

echo "state.json updated: mode=$mode full_scan_count=$full_scan_count knowledge_update_count=$knowledge_update_count"
