# HEARTBEAT.md - SysGuard 心跳配置

## 心跳任务定义
- **任务名称**: 系统健康检查
- **执行频率**: 每分钟一次
- **检查时间**: 7x24小时不间断
- **超时时间**: 30秒

## 健康检查项

### 1. 服务器资源检查

#### CPU使用率
```bash
cpu_usage=$(top -bn1 | grep "Cpu(s)" | awk '{print $2}' | cut -d'%' -f1)
if [ $cpu_usage -gt 80 ]; then warning "CPU使用率过高"; fi
```
- **阈值**: > 80% 警告

#### 内存使用
```bash
mem_usage=$(free | grep Mem | awk '{print $3/$2 * 100.0}')
if [ $(echo "$mem_usage > 85" | bc) -eq 1 ]; then warning "内存使用率过高"; fi
```
- **阈值**: > 85% 警告

#### 磁盘使用
```bash
disk_usage=$(df -h / | awk 'NR==2 {print $5}' | cut -d'%' -f1)
if [ $disk_usage -gt 90 ]; then critical "磁盘空间不足"; fi
```
- **阈值**: > 90% 严重告警

### 2. Docker容器检查
```bash
# 检查关键容器运行状态
# 关键容器: django, nginx, postgresql, redis, prometheus
docker ps --format '{{.Names}}' | grep -E "django|nginx|postgres|redis"
```
- **阈值**: 任何关键容器停止 → P1告警

### 3. 服务进程检查

#### 关键Agent进程
```bash
agents=("data-engineer" "quant-researcher" "portfolio-manager" "risk-officer" "system-ops")
for agent in "${agents[@]}"; do
  if ! pgrep -f "$agent" > /dev/null; then
    restart_agent "$agent"
  fi
done
```
- **检查进程**: data-engineer, quant-researcher, portfolio-manager, risk-officer, system-ops
- **阈值**: 进程不存在 → 自动重启

#### Nginx/Gunicorn/Celery进程
```bash
pgrep -f nginx && pgrep -f gunicorn && pgrep -f celery
```
- **阈值**: 进程不存在 → P1告警

### 4. 网络连通性检查
```bash
services=("prometheus:9090" "grafana:3000" "alertmanager:9093")
for service in "${services[@]}"; do
  if ! nc -z ${service%:*} ${service#*:} 2>/dev/null; then
    restart_service "${service%:*}"
  fi
done
```
- **检查服务**: prometheus:9090, grafana:3000, alertmanager:9093
- **阈值**: 连接失败 → 自动重启

### 5. 监控系统自检
```bash
if ! curl -s http://localhost:9090/-/healthy > /dev/null; then
  restart_prometheus
fi
```
- **检查端点**: Prometheus健康检查
- **阈值**: 失败 → 自动重启

## 异常处理流程

### 1. 资源告警（CPU>80%, 内存>85%）
- **处理**: 记录警告，发送通知
- **级别**: P2警告
- **动作**: 持续监控，阈值超2次升级P1

### 2. 进程异常（Agent挂掉）
- **处理**: 自动重启，发送警报
- **级别**: P1错误
- **动作**: 重启失败立即升级P0

### 3. 服务异常（监控服务挂掉）
- **处理**: 重启服务，发送紧急警报
- **级别**: P0严重
- **动作**: 重启失败立即通知CIO

### 4. 磁盘告警（使用率>90%）
- **处理**: 清理旧数据，发送紧急警报
- **级别**: P0严重
- **动作**: 清理后仍>90%立即通知CIO

### 5. 网络异常
- **处理**: 检查网络配置，发送警报
- **级别**: P1错误
- **动作**: 持续5分钟未恢复升级P0

## 告警规则
| 检查项 | 阈值 | 告警级别 |
|--------|------|----------|
| CPU使用率 | > 80% | P2警告 |
| 内存使用率 | > 85% | P2警告 |
| 磁盘使用率 | > 90% | P0严重 |
| 关键容器停止 | 任意 | P1错误 |
| Agent进程消失 | 任意 | 自动重启 |
| Nginx/Gunicorn/Celery消失 | 任意 | P1错误 |
| 监控服务连接失败 | 任意 | P0紧急 |
| Prometheus自检失败 | 任意 | 自动重启 |
| 网络异常 | 持续5分钟 | P0严重 |

## 告警渠道
- **飞书Webhook**: 唯一渠道
- **告警分级**: P0/P1即时推送，P2/P3按配置

## 心跳报告格式
```json
{
  "timestamp": "2024-01-01 12:00:00",
  "agent_id": "SO-001",
  "agent_name": "SysGuard",
  "status": "healthy",
  "system_metrics": {
    "cpu_usage_percent": 45.2,
    "memory_usage_percent": 62.8,
    "disk_usage_percent": 75.3,
    "load_average": [1.2, 1.5, 1.8],
    "network_rx_mbps": 12.5,
    "network_tx_mbps": 8.3
  },
  "agent_status": {
    "data-engineer": "running",
    "quant-researcher": "running",
    "portfolio-manager": "running",
    "risk-officer": "running",
    "system-ops": "running"
  },
  "service_status": {
    "prometheus": "healthy",
    "grafana": "healthy",
    "alertmanager": "healthy",
    "database": "healthy"
  },
  "alerts_active": 0,
  "uptime_days": 45
}
```

## 报告字段说明
| 字段 | 类型 | 说明 |
|------|------|------|
| timestamp | string | 报告时间 |
| agent_id | string | Agent编号 (SO-001) |
| agent_name | string | Agent名称 (SysGuard) |
| status | string | 整体状态 (healthy/warning/critical) |
| system_metrics | object | 系统指标 |
| agent_status | object | 各Agent运行状态 |
| service_status | object | 监控服务状态 |
| alerts_active | int | 当前活跃告警数 |
| uptime_days | int | 运行时长（天） |
