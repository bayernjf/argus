# Tier0 值班 Runbook

> 入口：Grafana「Tier0 可观测性总览」`http://127.0.0.1:3001/d/tier0-overview`。
> 所有命令在本机 `~/000mycodes/argus/infra/ops` 执行；容器均只绑 loopback。
> 先看全局行：`Tier0 服务健康` 里 Status=0 的服务、`不可用服务数 (up=0)`、`全局 5xx 速率`。再展开对应服务行。

## 通用动作

```bash
cd ~/000mycodes/argus/infra/ops
docker compose ps
docker compose logs --tail=50 otel-collector prometheus grafana
curl -fsS http://127.0.0.1:9090/-/ready
curl -fsS http://127.0.0.1:3001/api/health
```

- 指标缺失先查 Prometheus `Status → Targets`，再查 collector 日志里的 `Scrape job`。
- 告警规则改动后必须 `docker compose restart grafana`（规则不热加载）；看板 JSON 10s 热加载。
- 10 个服务都由 otel-collector 抓取，Prometheus `up{exported_job=...}` 是统一存活口径；告警 `tier0-service-down` 与看板同源。
- 发布后在 Grafana 打 annotation：`./scripts/mark-deploy.sh <service> <version>`。

## agent-world

- 指标：`http_requests_total{status}`、`http_request_duration_ms_bucket`、`runs_*`、`runs_cost_usd_total`。
- 存活口径：`up{exported_job="agent-world"}`（collector 抓取时生成）。
- 排查：`docker logs --tail=100 agent-world`；HTTP 5xx 看 `http_requests_total{status=~"5.."}`，延迟看 P95 bucket，Run 失败看 `runs_failed_total/runs_total`。
- 常见动作：先确认 `/metrics` 可抓，再查 API 依赖与 runner；不要直接重启正在跑的 Run。

## loom-backend

- 指标：`http_requests_total{exported_job="loom-backend"}`、`http_request_duration_seconds_bucket`、`up{exported_job="loom-backend"}`。
- 排查：`cd ~/000mycodes/loom && docker compose logs --tail=100 backend`；5xx 看 status 标签，延迟看 seconds bucket ×1000。
- 常见动作：视频/渲染队列积压时先停新任务，再查 worker；不要清 `loom-data` 卷。

## atlas

- 指标：`atlas_up`、`atlas_tenants_active`、`atlas_runs_total`。
- 排查：`cd ~/000mycodes/atlas && docker compose logs --tail=100 atlas`；先 `/healthz`，再查租户/Run 表。
- 常见动作：数据库连接失败先查 Postgres 容器与迁移；不要回滚已应用 migration。

## zeus

- 指标：`zeus_up`、`zeus_branches_in_flight`、`zeus_branches_queue_depth`、`zeus_branches_refused_total`、`zeus_executor_failure_rate`、`zeus_executor_latency_ms`、`zeus_queue_wait_ms`。
- 排查：`cd ~/000mycodes/zeus && docker compose logs --tail=100 zeus`；队列满先看执行 Agent 饱和与 `ZEUS_*` 限流，不要直接清队列。
- 常见动作：单执行 Agent 失败率高时摘除该 Agent；审批后端不可用时看 `DECISION_UNAVAILABLE`。

## commerce-os

- 指标：`commerce_up`、`commerce_orders{state}`、`commerce_gross_amount{currency}`、`commerce_net_amount{currency}`、退款族。
- 排查：`cd ~/000mycodes/commerce-os && docker compose logs --tail=100 commerce-os`；先 `/api/health`，再查订单状态与支付回调。
- 常见动作：金额异常先对账 `commerce_*_amount` 与订单表；不要手工改订单状态。

## growth-os

- 指标：`growth_up`、`growth_leads{status}`、`growth_lead_followups{state}`、`growth_campaigns`、`growth_outreach_drafts{status}`、`growth_research_reports`。
- 排查：`cd ~/000mycodes/growth-os && docker compose logs --tail=100 growth-os`；用 `npm run review -- list` 看待审 insight，`healthz` 含 DB/迁移/search 状态。
- 常见动作：在线搜索 422 先查 `GROWTH_SEARCH_BASE_URL/API_KEY`；不要切到 offline 冒充在线结果。

## model-hub

- 指标：`modelhub_up`、`modelhub_usage_calls`、`modelhub_usage_input_tokens`、`modelhub_usage_output_tokens`、`modelhub_usage_cost_micros`。
- 排查：`cd ~/000mycodes/model-hub && docker compose logs --tail=100 model-hub`；先 `/health`，再查项目/预算/密钥。
- 常见动作：预算拒绝先看 `billing_source` 与项目预算；不要外泄 key。

## growth-agent

- 指标：`growth_agent_up`、`growth_agent_tasks_total{status,type}`、`growth_agent_api_calls_total`、`growth_agent_api_cost_micros_total`。
- 排查：`cd ~/000mycodes/growth-agent && docker compose logs --tail=100 orchestrator`；CLI `check-config` 校验配置，`health --json` 查账本缺口。
- 常见动作：GSC auth 失败用 `gsc:auth --manual`；不要在没有 D2 的情况下自动外发。

## ops-console

- 指标：`ops_console_up`、`ops_console_notify_deliveries_total`、`ops_console_notify_deliveries{status}`。
- 排查：`cd ~/000mycodes/ops-console && docker compose logs --tail=100 ops-console`；先看审批/通知页，再看 webhook 配置。
- 常见动作：failed 通知先重试单条；不要批量重放已成功通知。

## agent-ops

- 指标：`agent_ops_up`、`agent_ops_tasks_total`、`agent_ops_runs{status}`、`agent_ops_usage_cost_usd`。
- 排查：宿主机 daemon 日志（`AGENT_OPS_HOST=0.0.0.0` 仅供 collector 抓取）；先 `/health`，再查任务/运行账本。
- 常见动作：失败运行先看 runtime/role 标签；不要删除任务账本。

## Trace

- Grafana 左侧 `Explore` → Tempo → 按 `service.name` 查询；时间窗与告警对齐。
- Tempo API：`curl 'http://127.0.0.1:3200/api/search?tags=service.name%3Dzeus'`。
- 没有 trace 但指标正常：查服务的 `OTEL_EXPORTER_OTLP_ENDPOINT` 是否指向 `http://127.0.0.1:4318` 或 `otel-collector:4318`。
- 看板 panel 8「最近 Trace（按服务）」是 table 面板，直接走 Tempo 前端 TraceQL；Trace ID 列可点开 Explore trace 视图。`traces` 面板在 Grafana 11.4 走 backend QueryData，当前 Tempo 后端不支持 TraceQL search，不要改回 `traces`。

## HTTP 探针

`blackbox` 容器（`prom/blackbox-exporter:v0.25.0`）按 `prometheus.yml` 的 `blackbox-http` job 探测 10 个 Tier0 服务的 `/metrics`：

- `probe_success`：1=HTTP 2xx，0=连接失败/非 200。
- `probe_http_status_code`：实际 HTTP 状态码。
- `probe_duration_seconds`：从 Prometheus 到目标 `/metrics` 的端到端耗时。

看板 panel 90「HTTP 探针（全服务）」按 `service` 展示三项指标。排查顺序：先 `curl -v http://<service>:<port>/metrics`，再查 `docker logs blackbox` 与 `docker exec blackbox wget -qO- http://host.docker.internal:3737/metrics`（agent-ops 宿主 daemon 场景）。

### 逐路由探针（2026-12-02）

`blackbox-route` job 用 `http_route` 模块探测 9 个在跑服务的关键读路径（每服务
health + read 两条，共 18 条）：`probe_success`、`probe_http_status_code`、
`probe_duration_seconds` 都带 `service` 与 `route` 标签。200/401/403 都算通过：
401/403 是预期鉴权挑战，只有 5xx 或连接失败才失败。看板 panel 91 与移动看板
「逐路由探针」按 `service + route` 展示；agent-ops daemon 未运行时只保留既有
`/metrics` 探针，不额外制造路由失败告警。

**口径边界**：这是边缘合成探针——它能证明某条路由当前返回 5xx/超时，但不等于
应用内真实用户流量的 5xx 速率；真实逐路由 RED 仍只有 agent-world、loom-backend
（暴露 `http_requests_total` 与 histogram）。不要用 `probe_*` 冒充业务请求量。

## 告警规则（2026-12-01）

告警文件 `grafana/provisioning/alerting/rules.yml`，共 14 条；改完必须
`docker compose restart grafana`。每条规则都带 `service`、`severity`、`runbook_url`
和 `dashboard_url` 标签/注解。

| 规则 UID | 服务 | 条件（5m 窗口） | 持续 |
|---|---|---|---|
| `tier0-service-down` | all | `count(up==0) > 0`，含 collector 抓取失败 | 1m |
| `tier0-agent-world-http-5xx` | agent-world | 5xx > 0.05 req/s | 2m |
| `tier0-loom-http-5xx` | loom-backend | 5xx > 0.05 req/s | 2m |
| `tier0-agent-world-http-latency` | agent-world | P95 > 1000ms | 5m |
| `tier0-loom-http-latency` | loom-backend | P95 > 1000ms（seconds bucket ×1000） | 5m |
| `tier0-run-failed-spike` | agent-world | Run 失败率 > 50% | 5m |
| `tier0-zeus-queue-backlog` | zeus | 队列深度 > 10 | 5m |
| `tier0-ops-notify-failed` | ops-console | failed 通知 > 0 | 5m |
| `tier0-http-probe-down` | 按 `service` | `probe_success == 0`（HTTP 探针失败） | 1m |
| `tier0-http-probe-5xx` | 按 `service` | `probe_http_status_code >= 500` | 2m |
| `tier0-http-probe-slow` | 按 `service` | `probe_duration_seconds > 3` | 5m |
| `tier0-route-probe-down` | 按 `service,route` | `probe_success == 0`（逐路由探针失败） | 2m |
| `tier0-route-probe-5xx` | 按 `service,route` | `probe_http_status_code >= 500` | 1m |
| `tier0-route-probe-slow` | 按 `service,route` | `probe_duration_seconds > 2` | 5m |

应用内真实流量 5xx/逐路由 RED 仍只覆盖 agent-world 与 loom-backend（只有这两项有
`http_requests_total` / HTTP histogram）；其余 8 个服务现由 blackbox `/metrics`
探针 + `blackbox-route` 关键读路径探针覆盖可用性、状态码与端到端耗时。边缘探针
不伪造应用内真实 5xx 速率，口径见上节。`NoData` 不触发，避免无流量时误报。

### 发布标注

```bash
./scripts/mark-deploy.sh <service> <version> "optional text"
```

脚本调用 Grafana `/api/annotations`，写入 `deploy`/service/version 标签；看板
`Deployments` 图层按 `deploy` 标签显示。验证：

```bash
curl -sS -u admin:admin 'http://127.0.0.1:3001/api/annotations?dashboardUID=tier0-overview'
```
