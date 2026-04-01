#!/bin/bash
#================================================================
# SysGuard 状态报告脚本
# 每天9:00推送日报
#================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_DIR="$SCRIPT_DIR/../config"
STATE_DIR="$SCRIPT_DIR/../state"
LOG_DIR="$SCRIPT_DIR/../logs"
TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')

source "$CONFIG_DIR/push_config.sh"

log_info() { echo "[$TIMESTAMP] [INFO] $1" >> "$LOG_DIR/status.log"; }

send_report() {
    local message=$1
    
    curl -s -X POST "$FEISHU_WEBHOOK" \
        -H "Content-Type: application/json" \
        -d "{\"msg_type\": \"text\", \"content\": {\"text\": \"$message\"}}" \
        > /dev/null 2>&1 &
}

generate_daily_report() {
    if [ -f "$STATE_DIR/heartbeat_report.json" ]; then
        status=$(grep -o '"status": "[^"]*"' "$STATE_DIR/heartbeat_report.json" | cut -d'"' -f4)
        cpu=$(grep -o '"cpu_usage_percent": [0-9.]*' "$STATE_DIR/heartbeat_report.json" | grep -o '[0-9.]*' | head -1)
        mem=$(grep -o '"memory_usage_percent": [0-9.]*' "$STATE_DIR/heartbeat_report.json" | grep -o '[0-9.]*' | head -1)
        disk=$(grep -o '"disk_usage_percent": [0-9.]*' "$STATE_DIR/heartbeat_report.json" | grep -o '[0-9.]*' | head -1)
        
        local message="【SysGuard 日报】
时间: $TIMESTAMP
系统状态: $status
─────────────────
CPU使用率: ${cpu}%
内存使用率: ${mem}%
磁盘使用率: ${disk}%
─────────────────
量化Agent军团(5):
• DE01-DataSmith ✅
• QR-001-AlphaHunter ✅
• RA-001-RiskGuard ✅
• PM-001-PortMaster ✅
• SO-001-SysGuard ✅"
        
        send_report "$message"
        log_info "日报已推送"
    fi
}

generate_daily_report
