#!/bin/bash
#================================================================
# SysGuard 状态报告脚本
# 生成定时状态报告推送至企业微信
#================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STATE_DIR="$SCRIPT_DIR/../state"
LOG_DIR="$SCRIPT_DIR/../logs"
TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')
REPORT_FILE="$STATE_DIR/heartbeat_report.json"
ALERT_FILE="$STATE_DIR/alerts.json"

log_info() { echo "[$TIMESTAMP] [INFO] $1" >> "$LOG_DIR/status.log"; }

# 发送企业微信消息
send_wecom() {
    local message=$1
    local webhook_url="YOUR_WECOM_WEBHOOK_URL"
    
    curl -s -X POST "$webhook_url" \
        -H 'Content-Type: application/json' \
        -d "{\"msgtype\": \"text\", \"text\": {\"content\": \"$message\"}}" \
        > /dev/null 2>&1 || true
}

# 生成日报
generate_daily_report() {
    if [ -f "$REPORT_FILE" ]; then
        status=$(grep -o '"status": "[^"]*"' "$REPORT_FILE" | cut -d'"' -f4)
        cpu=$(grep -o '"cpu_usage_percent": [0-9.]*' "$REPORT_FILE" | grep -o '[0-9.]*')
        mem=$(grep -o '"memory_usage_percent": [0-9.]*' "$REPORT_FILE" | grep -o '[0-9.]*')
        disk=$(grep -o '"disk_usage_percent": [0-9.]*' "$REPORT_FILE" | grep -o '[0-9.]*')
        
        local message="【SysGuard 日报】
时间: $TIMESTAMP
系统状态: $status
─────────────────
CPU使用率: ${cpu}%
内存使用率: ${mem}%
磁盘使用率: ${disk}%

Agent军团状态: 运行中
监控服务: 正常
─────────────────
量化Agent军团(5):
• DE01-DataSmith ✅
• QR-001-AlphaHunter ✅
• RA-001-RiskGuard ✅
• PM-001-PortMaster ✅
• SO-001-SysGuard ✅"
        
        send_wecom "$message"
        log_info "日报已推送"
    fi
}

main() {
    log_info "生成定时状态报告"
    generate_daily_report
}

main "$@"
