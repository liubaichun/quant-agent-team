# SysGuard 全自动运行系统

## 系统架构

```
┌─────────────────────────────────────────────────────────────┐
│                    SysGuard 全自动运维系统                    │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│  ┌─────────────┐    ┌─────────────┐    ┌─────────────┐     │
│  │  heartbeat  │───►│  recovery   │───►│   status    │     │
│  │  每分钟     │    │  每分钟     │    │  每天9:00   │     │
│  └─────────────┘    └─────────────┘    └─────────────┘     │
│         │                  │                  │             │
│         ▼                  ▼                  ▼             │
│  ┌─────────────┐    ┌─────────────┐    ┌─────────────┐     │
│  │  logs/      │    │  state/     │    │  企业微信    │     │
│  │  日志目录   │    │  状态目录   │    │  推送告警   │     │
│  └─────────────┘    └─────────────┘    └─────────────┘     │
│                                                             │
└─────────────────────────────────────────────────────────────┘
```

## 定时任务

| 任务 | 频率 | 脚本 | 说明 |
|------|------|------|------|
| 心跳检查 | 每分钟 | heartbeat.sh | 5项健康检查+告警 |
| 自动恢复 | 每分钟 | recovery.sh | Agent进程自动重启 |
| 定时报告 | 每天9:00 | status.sh | 日报推送企业微信 |

## 检查项

1. **服务器资源**: CPU/内存/磁盘
2. **Docker容器**: django/nginx/postgres/redis/prometheus
3. **服务进程**: 5个Agent + Nginx/Gunicorn/Celery
4. **网络连通性**: prometheus/grafana/alertmanager
5. **监控系统**: Prometheus自检

## 告警级别

| 级别 | 说明 | 处理 |
|------|------|------|
| P0 | 严重/服务宕机 | 即时告警+重启 |
| P1 | 功能异常 | 即时告警 |
| P2 | 警告 | 记录+通知 |

## 目录结构

```
system-ops/
├── scripts/           # 运行脚本
│   ├── heartbeat.sh   # 心跳检查
│   ├── recovery.sh    # 自动恢复
│   ├── status.sh      # 状态报告
│   └── startup.sh     # 启动脚本
├── logs/              # 日志目录
├── state/             # 状态目录
│   ├── heartbeat_report.json  # 心跳报告
│   ├── alerts.json    # 告警状态
│   └── restart_queue.txt      # 重启队列
└── *.md              # 身份文件(7个)
```

## 使用命令

```bash
# 启动系统
./scripts/startup.sh

# 查看心跳报告
cat state/heartbeat_report.json

# 查看告警状态
cat state/alerts.json

# 查看日志
tail -f logs/heartbeat.log

# 查看定时任务
crontab -l
```

## 配置

### 企业微信Webhook
在 heartbeat.sh 和 status.sh 中配置:
```bash
webhook_url="YOUR_WECOM_WEBHOOK_URL"
```

### 修改检查阈值
编辑 heartbeat.sh 中的阈值变量:
- CPU_WARNING=80
- MEM_WARNING=85
- DISK_CRITICAL=90
