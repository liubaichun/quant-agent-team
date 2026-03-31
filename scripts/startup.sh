#!/bin/bash
#================================================================
# SysGuard 启动脚本
# 初始化全部服务
#================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_DIR="$SCRIPT_DIR/../logs"
STATE_DIR="$SCRIPT_DIR/../state"
TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')

echo "[$TIMESTAMP] ========== SysGuard 启动中 =========="

# 检查cron服务
if ! systemctl is-active --quiet cron 2>/dev/null; then
    echo "[$TIMESTAMP] 启动cron服务..."
    systemctl start cron 2>/dev/null || service cron start 2>/dev/null || true
fi

# 初始化目录
mkdir -p "$LOG_DIR" "$STATE_DIR"

# 初始化状态文件
[ ! -f "$STATE_DIR/alerts.json" ] && echo '{"active_alerts": 0, "last_check": ""}' > "$STATE_DIR/alerts.json"
[ ! -f "$STATE_DIR/heartbeat_report.json" ] && echo '{}' > "$STATE_DIR/heartbeat_report.json"

# 首次执行心跳检查
echo "[$TIMESTAMP] 执行首次心跳检查..."
$SCRIPT_DIR/heartbeat.sh

# 验证心跳报告
if [ -f "$STATE_DIR/heartbeat_report.json" ]; then
    status=$(cat "$STATE_DIR/heartbeat_report.json" | grep -o '"status": "[^"]*"' | cut -d'"' -f4)
    echo "[$TIMESTAMP] 心跳检查完成 - 状态: $status"
else
    echo "[$TIMESTAMP] 心跳检查完成 - 状态: unknown"
fi

echo "[$TIMESTAMP] ========== SysGuard 启动完成 =========="
echo "[$TIMESTAMP] 定时任务已配置:"
crontab -l | grep sysguard

# 企业微信通知
echo "[$TIMESTAMP] 发送启动通知..."
$SCRIPT_DIR/status.sh

echo "[$TIMESTAMP] 系统就绪 ✅"
