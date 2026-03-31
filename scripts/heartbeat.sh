#!/bin/bash
#================================================================
# SysGuard 心跳健康检查脚本
# 执行频率: 每分钟
# 编号: SO-001
#================================================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_DIR="$SCRIPT_DIR/../logs"
STATE_DIR="$SCRIPT_DIR/../state"
TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')
ALERT_FILE="$STATE_DIR/alerts.json"
HOSTNAME=$(hostname)

# 初始化告警状态
[ ! -d "$STATE_DIR" ] && mkdir -p "$STATE_DIR"
[ ! -f "$ALERT_FILE" ] && echo '{"active_alerts": 0, "last_check": ""}' > "$ALERT_FILE"

# 日志函数
log_info() { echo "[$TIMESTAMP] [INFO] $1" >> "$LOG_DIR/heartbeat.log"; }
log_warn() { echo "[$TIMESTAMP] [WARN] $1" >> "$LOG_DIR/heartbeat.log"; }
log_error() { echo "[$TIMESTAMP] [ERROR] $1" >> "$LOG_DIR/heartbeat.log"; }

#================================================================
# 1. 服务器资源检查
#================================================================
check_resources() {
    log_info "检查服务器资源..."
    
    # CPU使用率
    cpu_usage=$(top -bn1 | grep "Cpu(s)" | awk '{print $2}' | cut -d'%' -f1)
    cpu_status="healthy"
    if (( $(echo "$cpu_usage > 80" | bc -l) )); then
        cpu_status="warning"
        log_warn "CPU使用率过高: ${cpu_usage}%"
        send_alert "P2" "CPU使用率过高" "当前: ${cpu_usage}%"
    fi
    
    # 内存使用率
    mem_usage=$(free | grep Mem | awk '{print $3/$2 * 100.0}')
    mem_status="healthy"
    if (( $(echo "$mem_usage > 85" | bc -l) )); then
        mem_status="warning"
        log_warn "内存使用率过高: ${mem_usage}%"
        send_alert "P2" "内存使用率过高" "当前: ${mem_usage}%"
    fi
    
    # 磁盘使用率
    disk_usage=$(df -h / | awk 'NR==2 {print $5}' | cut -d'%' -f1)
    disk_status="healthy"
    if [ "$disk_usage" -gt 90 ]; then
        disk_status="critical"
        log_error "磁盘空间不足: ${disk_usage}%"
        send_alert "P0" "磁盘空间不足" "当前: ${disk_usage}%"
    fi
    
    echo "$cpu_usage $mem_usage $disk_usage $cpu_status $mem_status $disk_status"
}

#================================================================
# 2. Docker容器检查
#================================================================
check_docker() {
    log_info "检查Docker容器..."
    
    critical_containers=("django" "nginx" "postgresql" "redis" "prometheus")
    docker_status="healthy"
    
    for container in "${critical_containers[@]}"; do
        if ! docker ps --format '{{.Names}}' | grep -q "$container"; then
            docker_status="error"
            log_error "关键容器停止: $container"
            send_alert "P1" "关键容器停止" "$container 已停止，正在重启..."
            docker restart "$container" 2>/dev/null || true
        fi
    done
    
    echo "$docker_status"
}

#================================================================
# 3. 服务进程检查
#================================================================
check_processes() {
    log_info "检查服务进程..."
    
    agents=("data-engineer" "quant-researcher" "portfolio-manager" "risk-officer" "system-ops")
    infra_procs=("nginx" "gunicorn" "celery")
    process_status="healthy"
    
    # 检查Agent进程
    for agent in "${agents[@]}"; do
        if ! pgrep -f "$agent" > /dev/null 2>&1; then
            log_warn "Agent进程消失: $agent，尝试重启..."
            process_status="warning"
            # 记录需要重启
            echo "$agent" >> "$STATE_DIR/restart_queue.txt"
        fi
    done
    
    # 检查基础设施进程
    for proc in "${infra_procs[@]}"; do
        if ! pgrep -f "$proc" > /dev/null 2>&1; then
            log_error "基础设施进程消失: $proc"
            process_status="error"
            send_alert "P1" "服务进程消失" "$proc 已停止"
        fi
    done
    
    echo "$process_status"
}

#================================================================
# 4. 网络连通性检查
#================================================================
check_network() {
    log_info "检查网络连通性..."
    
    services=("prometheus:9090" "grafana:3000" "alertmanager:9093")
    network_status="healthy"
    
    # 检查外网
    if ! ping -c 2 8.8.8.8 > /dev/null 2>&1; then
        network_status="error"
        log_error "外网连接失败"
        send_alert "P1" "网络异常" "外网连接失败"
    fi
    
    # 检查内网端口
    for service in "${services[@]}"; do
        host=$(echo "$service" | cut -d: -f1)
        port=$(echo "$service" | cut -d: -f2)
        if ! nc -z localhost "$port" > /dev/null 2>&1; then
            network_status="error"
            log_error "端口 $port 服务未启动: $host"
            send_alert "P1" "服务端口异常" "$host:$port 未响应"
        fi
    done
    
    echo "$network_status"
}

#================================================================
# 5. 监控系统自检
#================================================================
check_monitoring() {
    log_info "检查监控系统..."
    
    monitoring_status="healthy"
    
    if ! curl -s http://localhost:9090/-/healthy > /dev/null 2>&1; then
        monitoring_status="error"
        log_error "Prometheus健康检查失败"
        send_alert "P0" "监控系统异常" "Prometheus健康检查失败，正在重启..."
        systemctl restart prometheus 2>/dev/null || docker restart prometheus 2>/dev/null || true
    fi
    
    echo "$monitoring_status"
}

#================================================================
# 告警推送（企业微信）
#================================================================
send_alert() {
    local level=$1
    local title=$2
    local content=$3
    
    log_info "发送告警 [$level]: $title - $content"
    
    # 企业微信Webhook推送
    webhook_url="YOUR_WECOM_WEBHOOK_URL"
    
    local message="【$level】$title
时间: $TIMESTAMP
主机: $HOSTNAME
内容: $content"
    
    curl -s -X POST "$webhook_url" \
        -H 'Content-Type: application/json' \
        -d "{\"msgtype\": \"text\", \"text\": {\"content\": \"$message\"}}" \
        > /dev/null 2>&1 || true
    
    # 更新告警计数
    local count=$(cat "$ALERT_FILE" | grep -o '"active_alerts": [0-9]*' | grep -o '[0-9]*')
    echo "{\"active_alerts\": $((count + 1)), \"last_check\": \"$TIMESTAMP\"}" > "$ALERT_FILE"
}

#================================================================
# 生成心跳报告
#================================================================
generate_report() {
    local cpu_usage=$1
    local mem_usage=$2
    local disk_usage=$3
    local docker_status=$4
    local process_status=$5
    local network_status=$6
    local monitoring_status=$7
    
    local overall_status="healthy"
    if [[ "$docker_status" == "error" ]] || [[ "$process_status" == "error" ]] || [[ "$network_status" == "error" ]] || [[ "$monitoring_status" == "error" ]]; then
        overall_status="critical"
    elif [[ "$docker_status" == "warning" ]] || [[ "$process_status" == "warning" ]]; then
        overall_status="warning"
    fi
    
    cat > "$STATE_DIR/heartbeat_report.json" << EOF
{
  "timestamp": "$TIMESTAMP",
  "agent_id": "SO-001",
  "agent_name": "SysGuard",
  "status": "$overall_status",
  "system_metrics": {
    "cpu_usage_percent": $cpu_usage,
    "memory_usage_percent": $mem_usage,
    "disk_usage_percent": $disk_usage
  },
  "docker_status": "$docker_status",
  "process_status": "$process_status",
  "network_status": "$network_status",
  "monitoring_status": "$monitoring_status",
  "uptime_days": $(cut -d. -f1 /proc/uptime 2>/dev/null || echo 0)
}
EOF
    
    log_info "心跳报告已生成: $overall_status"
}

#================================================================
# 主流程
#================================================================
main() {
    log_info "========== 心跳检查开始 =========="
    
    # 执行各项检查
    resources=$(check_resources)
    cpu_usage=$(echo "$resources" | awk '{print $1}')
    mem_usage=$(echo "$resources" | awk '{print $2}')
    disk_usage=$(echo "$resources" | awk '{print $3}')
    docker_status=$(check_docker)
    process_status=$(check_processes)
    network_status=$(check_network)
    monitoring_status=$(check_monitoring)
    
    # 生成报告
    generate_report "$cpu_usage" "$mem_usage" "$disk_usage" "$docker_status" "$process_status" "$network_status" "$monitoring_status"
    
    log_info "========== 心跳检查完成 =========="
}

main "$@"
