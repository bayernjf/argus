# T0-M4 zeus 面板证据（2026-12-11）

真实 run：`b-014`「T0-M4 指标验收（无改动）」→ org task `task-mxisvitg-0jbf7`，runtime `auriga`，`done`，attempts 1，duration 10453 ms。

## 截图

`panel-<id>.png` 是 `tier0-overview` 对应面板 2 小时窗口的截图（Grafana 11.4，Service=All）：

| 文件 | 面板 | 读数 |
|---|---|---|
| `panel-14.png` | zeus 存活 | 在线（`zeus_up=1`） |
| `panel-15.png` | zeus 在途分支 | 0（run 期间 peak 为 1，`zeus_branches_in_flight_max=1`） |
| `panel-16.png` | zeus 排队 / 拒绝 | 0 / 0（无并发上限，队列不生效） |
| `panel-17.png` | zeus 分支速率：终态 / 背压 | 17:45 处 `完成` 抬升（`rate(completed[5m])≈0.0035/s`） |
| `panel-18.png` | zeus 每执行 Agent 失败率 | `auriga` 线在 0%（`failure_rate=0`） |
| `panel-19.png` | zeus 延迟 P95：派发 / 排队 | `auriga` 派发 P95 ≈ 10.4s（10453 ms）；排队无数据是预期 |
| `panel-20.png` | zeus 日志（容器 stdout） | launchd 宿主日志经 Alloy file tail 入 Loki，可见 09:43 启动与 09:45 run 段 |
| `zeus-panels.png` | 上述七张的拼图 | — |

## Prometheus 复核（2026-12-11 17:50 CST）

```
zeus_up{exported_job="zeus"}                                  1
zeus_branches_in_flight_max{exported_job="zeus"}              1
zeus_branches_finished_total{exported_job="zeus"}             1
zeus_executor_calls_total{exported_job="zeus",executor="auriga"} 1
zeus_executor_failure_rate{exported_job="zeus",executor="auriga"} 0
zeus_executor_latency_ms{stat="p95",exported_job="zeus",executor="auriga"} 10453
```

## 拓扑说明

collector 原抓 `zeus:8787`（demo 容器，12-07 后无新 run），与 Tier0 实际运行体不是同一个。现改为 `host.docker.internal:8790`（collector 加 `host.docker.internal:host-gateway`）；launchd zeus 的 `data/logs/` 由 Alloy 文件采集，沿用 `container="zeus"` 标签。

## 未纳入

- 排队 P95 无数据：org 路径没有并发上限，`queue_wait` 只有配上 cap 才有意义；面板保留空态，不伪造 0 值时间线。
- `Grafana Image Renderer` 插件在 linux/arm64 无构建，面板图改用浏览器截图，不是 Render API。
