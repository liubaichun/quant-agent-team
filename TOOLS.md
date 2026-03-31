# TOOLS.md - SysGuard 工具清单

## 监控工具
| 工具 | 用途 |
|------|------|
| prometheus | 指标监控 |
| grafana | 可视化监控 |
| alertmanager | 报警管理 |
| node_exporter | 节点监控 |
| blackbox_exporter | 黑盒监控 |

## 日志工具
| 工具 | 用途 |
|------|------|
| loki | 日志聚合 |
| promtail | 日志收集 |
| elasticsearch | 日志存储 |
| kibana | 日志分析 |

## 系统管理
| 工具 | 用途 |
|------|------|
| ansible | 配置管理 |
| docker | 容器管理 |
| kubernetes | 容器编排 |
| supervisor | 进程管理 |
| systemd | 服务管理 |

## 备份工具
| 工具 | 用途 |
|------|------|
| borgbackup | 数据备份 |
| restic | 增量备份 |
| rsync | 文件同步 |
| mysqldump | 数据库备份 |

## 安全工具
| 工具 | 用途 |
|------|------|
| fail2ban | 入侵防御 |
| ufw | 防火墙 |
| clamav | 病毒扫描 |
| lynis | 安全审计 |

## 性能工具
| 工具 | 用途 |
|------|------|
| htop | 进程监控 |
| iotop | IO监控 |
| nethogs | 网络监控 |
| glances | 系统监控 |

## 工具使用规范
1. 所有监控必须设置合理的阈值
2. 所有报警必须可操作、可解决
3. 所有变更必须通过变更管理
4. 所有备份必须定期测试恢复
5. 所有安全事件必须记录和审计
