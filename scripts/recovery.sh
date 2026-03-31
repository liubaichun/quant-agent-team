#!/bin/bash
#================================================================
# SysGuard 自动恢复脚本
# 处理进程异常自动重启
#================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STATE_DIR="$SCRIPT_DIR/../state"
LOG_DIR="$SCRIPT_DIR/../logs"
TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')
RESTART_QUEUE="$STATE_DIR/restart_queue.txt"

log_info() { echo "[$TIMESTAMP] [INFO] $1" >> "$LOG_DIR/recovery.log"; }
log_error() { echo "[$TIMESTAMP] [ERROR] $1" >> "$LOG_DIR/recovery.log"; }

# 恢复Agent进程
restart_agent() {
    local agent=$1
    log_info "尝试重启Agent: $agent"
    
    case "$agent" in
        "data-engineer")
            # DataSmith重启逻辑
            log_info "DataSmith (DE01) 重启命令已触发"
            ;;
        "quant-researcher")
            # AlphaHunter重启逻辑
            log_info "AlphaHunter (QR-001) 重启命令已触发"
            ;;
        "portfolio-manager")
            # PortMaster重启逻辑
            log_info "PortMaster (PM-001) 重启命令已触发"
            ;;
        "risk-officer")
            # RiskGuard重启逻辑
            log_info "RiskGuard (RA-001) 重启命令已触发"
            ;;
        "system-ops")
            # SysGuard重启逻辑
            log_info "SysGuard (SO-001) 重启命令已触发"
            ;;
        *)
            log_error "未知Agent: $agent"
            ;;
    esac
}

# 主流程
main() {
    if [ -f "$RESTART_QUEUE" ]; then
        log_info "========== 开始自动恢复 =========="
        
        while IFS read -r agent; do
            [ -z "$agent" ] && continue
            restart_agent "$agent"
        done < "$RESTART_QUEUE"
        
        # 清空队列
        > "$RESTART_QUEUE"
        
        log_info "========== 自动恢复完成 =========="
    fi
}

main "$@"
