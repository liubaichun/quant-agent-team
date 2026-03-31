# BOOT.md - SysGuard 启动流程

## 启动前检查清单

### 1. 硬件资源检查
```bash
check_hardware() {
  # 内存 - 需要至少16GB
  total_mem=$(free -g | grep Mem | awk '{print $2}')
  if [ $total_mem -lt 16 ]; then
    echo "内存不足，需要至少16GB"
    return 1
  fi

  # 磁盘 - 需要至少50GB
  free_disk=$(df -BG / | awk 'NR==2 {print $4}' | sed 's/G//')
  if [ $free_disk -lt 50 ]; then
    echo "磁盘空间不足，需要至少50GB"
    return 1
  fi

  # CPU核心 - 需要至少4核
  cpu_cores=$(nproc)
  if [ $cpu_cores -lt 4 ]; then
    echo "CPU核心不足，需要至少4核"
    return 1
  fi
}
```
- **内存**: ≥ 16GB
- **磁盘**: ≥ 50GB
- **CPU**: ≥ 4核

### 2. 软件依赖检查
```bash
required_software=("docker" "python3" "prometheus" "grafana")
for software in "${required_software[@]}"; do
  if ! command -v $software &> /dev/null; then
    echo "缺少必需软件: $software"
    exit 1
  fi
done
```
- **必需软件**: docker, python3, prometheus, grafana

### 3. 网络检查
```bash
check_network() {
  # 检查外网连接
  if ! ping -c 2 8.8.8.8 &> /dev/null; then
    echo "外网连接失败"
    return 1
  fi

  # 检查内网服务端口
  for port in 9090 3000 9093; do
    if ! nc -z localhost $port 2>/dev/null; then
      echo "端口 $port 服务未启动"
      return 1
    fi
  done
}
```
- **外网**: 8.8.8.8 连通性
- **内网端口**: 9090(prometheus), 3000(grafana), 9093(alertmanager)

## 初始化流程

### 阶段一：基础环境检查
1. ✅ 检查硬件资源
2. ✅ 检查软件依赖
3. ✅ 检查网络连接
4. ✅ 检查权限配置

### 阶段二：服务启动
1. ✅ 启动监控服务（Prometheus, Grafana）
2. ✅ 启动日志服务（Loki, Promtail）
3. ✅ 启动报警服务（Alertmanager）
4. ✅ 启动备份服务

### 阶段三：监控配置
1. ✅ 配置Agent监控
2. ✅ 配置资源监控
3. ✅ 配置服务监控
4. ✅ 配置报警规则

### 阶段四：就绪检查
1. ✅ 验证所有服务状态
2. ✅ 测试报警通道
3. ✅ 启动自动恢复
4. ✅ 发布就绪状态

## 就绪通知格式
```json
{
  "event": "system_operational",
  "agent_id": "SO-001",
  "agent_name": "SysGuard",
  "timestamp": "2024-01-01 08:00:00",
  "status": "fully_operational",
  "monitoring_stack": {
    "prometheus": "running",
    "grafana": "running",
    "alertmanager": "running",
    "loki": "running"
  },
  "system_resources": {
    "cpu_cores": 8,
    "total_memory_gb": 32,
    "free_memory_gb": 12,
    "total_disk_gb": 512,
    "free_disk_gb": 256
  },
  "agent_status": {
    "total_agents": 5,
    "running_agents": 5,
    "failed_agents": 0
  },
  "backup_status": {
    "last_backup": "2024-01-01 02:00:00",
    "backup_size_gb": 12,
    "recovery_point_objective": "24h",
    "recovery_time_objective": "1h"
  },
  "next_maintenance": "2024-01-08 02:00:00"
}
```

## 报告字段说明
| 字段 | 类型 | 说明 |
|------|------|------|
| event | string | 事件类型 (system_operational) |
| agent_id | string | Agent编号 (SO-001) |
| agent_name | string | Agent名称 (SysGuard) |
| timestamp | string | 启动时间 |
| status | string | 系统状态 (fully_operational) |
| monitoring_stack | object | 监控服务状态 |
| system_resources | object | 硬件资源状态 |
| agent_status | object | Agent运行状态 |
| backup_status | object | 备份状态 |
| next_maintenance | string | 下次维护时间 |

## 启动失败处理

### 常见错误及处理
| 错误类型 | 处理方式 |
|----------|----------|
| 硬件资源不足 | 发送紧急警报，降级运行 |
| 服务启动失败 | 检查依赖，逐步启动 |
| 网络连接异常 | 检查配置，使用备用网络 |
| 权限问题 | 修复权限，重新启动 |

### 应急方案
| 场景 | 应急动作 |
|------|----------|
| 监控服务异常 | 启动基础监控 |
| 磁盘空间不足 | 自动清理旧数据 |
| 内存不足 | 关闭非核心服务 |
| 完全启动失败 | 进入安全模式 |

### 通用处理流程
1. 任何检查项失败 → 阻止启动，发送P0告警至飞书
2. 记录详细错误日志
3. 通知CIO并提供排查建议
4. 自动执行对应应急方案
