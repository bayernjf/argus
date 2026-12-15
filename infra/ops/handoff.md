# Handoff — Argus Ops

## 待办登记（标准）

> 活跃待办以仓根 [`../../handoff.md`](../../handoff.md) 的 `## 待办登记（标准）` 为唯一入口；本表只保留模块级完成记录，详细背景见下方原有章节。
> 最近同步：2026-12-11

<!-- tier:todos v1 -->
| id | title | status | priority | owner | next | evidence | updated |
|---|---|---|---|---|---|---|---|
| OB-01 | 其余 Tier0 服务指标接入 | done | p2 | self | model-hub / growth-agent / ops-console / agent-ops / agent-world 五服务均端到端现测：前四者 `*_up=1` 抓到样本；agent-world `runs_total{status="done"}=1` 经 collector 抓到 | `infra/ops/handoff.md` | 2026-11-27 |
| OB-03 | 逐路由探针与移动看板 | done | p2 | self | `blackbox-route` 18 条关键读路径 + panel 91 + mobile 看板；三条路由告警 `health=ok` | `infra/ops/docs/ui-ux-review-2026-12-01.md` | 2026-12-02 |
| OB-04 | apollo 退役后的采集清理 | done | p2 | self | Prometheus / collector / alert / overview / mobile / runbook 移除 apollo；服务端点从 10 降到 9；Grafana `Service` 变量改为 6 个产品选项（commerce 聚合四个组件端点） | `infra/ops/prometheus/prometheus.yml`、`infra/ops/otel/collector-config.yaml`、`infra/ops/grafana/dashboards/tier0-overview.json` | 2026-12-05 |
| OB-05 | commerce 四端点统一到 commerce 产品标签 | done | p2 | self | collector 用单个 `job_name=commerce` 抓四个组件，`component` 保留 `commerce-os` / `growth-os` / `growth-agent` / `ops-console`；blackbox 的 `service` 统一为 `commerce`；看板 `Service` 6 产品，`Trace Service` 保留组件映射；`tier0-service-down` 按产品计数 | `infra/ops/otel/collector-config.yaml`、`infra/ops/prometheus/prometheus.yml`、`infra/ops/grafana/dashboards/tier0-overview.json` | 2026-12-05 |
| OB-06 | agent-world 退出监控、抓取目标改容器真名 | done | p2 | self | 删 agent-world 的 collector job、1 条 `/metrics` 探针、2 条路由探针与 3 条告警（14→11）；8 个 target 由 compose 别名改为容器真名（`infra-backend-1`、`atlas-atlas-1`、`commerce-os-commerce-os-1`、`growth-agent-orchestrator-1` 等）；agent-world 容器已 `compose stop`（保留卷）；实测 `up==1` 33、`probe_success` 24/24 | `infra/ops/otel/collector-config.yaml`、`infra/ops/prometheus/prometheus.yml`、`infra/ops/grafana/dashboards/tier0-overview.json` | 2026-12-09 |
| OB-07 | OTLP 内部端口回归修复 | done | p1 | self | `a1417d4` 误把 collector 内部监听 4317/4318 与 tempo exporter 端点一并改成 8714/8715，trace 链路断（`smoke-test.sh` rc=52、日志 `tempo:8714 connection refused`）；回改为 4317/4318 与 `tempo:4317`，宿主映射 8714/8715→4317/4318 不变；`smoke-test.sh` PASS | `infra/ops/otel/collector-config.yaml` | 2026-12-09 |
| OB-08 | 日志链路（Loki + Alloy） | done | p2 | self | `loki`（3.5.0，`127.0.0.1:8710`，filesystem 卷 + 7 天保留 + compactor）与 `alloy`（v1.6.1，Docker API 读容器 stdout，只读 socket）入栈；collector 增加 `logs` pipeline（`otlphttp/loki` → `loki:3100/otlp`）；Grafana 增加 Loki 数据源与 `TraceID` 派生字段。实测：34 个容器已索引、`{container="zeus"}` 可查回启动日志、OTLP 合成日志 `t0m5.otlp.smoke` 端到端可查；`./smoke-test.sh` 新增第 3 段并 PASS。macOS 上无法做文件式采集（日志在 Docker Desktop VM 内），故用 Alloy 走 Docker API | `infra/ops/loki/loki-config.yaml`、`infra/ops/alloy/config.alloy`、`infra/ops/docker-compose.yml` | 2026-12-10 |
| OB-09 | zeus 日志入口（看板 → Explore） | done | p2 | self | `tier0-overview` 的 zeus 折叠行新增日志面板 id 20（loki `{container="zeus"}`，带空态说明），行标题 + 6 个既有面板各加「本次 run 日志」链接（Explore `panes` 格式，loki uid，now-3h）；Grafana 热加载后经 API 复核：nested 7 面板、7 处链接、`/explore?...` 返回 200 且 panes 可解析。**2026-12-11 出数验证**：launchd zeus 的 `data/logs/{serve,daily}.log` 由 Alloy file tail 进 Loki（`job=zeus-host`，沿用 `container=zeus` 标签）；`b-014` 实跑后 `{container="zeus"}` 可查 09:45 段，面板不再空 | `infra/ops/grafana/dashboards/tier0-overview.json`、`infra/ops/alloy/config.alloy`、`infra/ops/docker-compose.yml` | 2026-12-11 |
| OB-10 | zeus 指标接真身（T0-M4） | done | p1 | self | collector 原抓 `zeus:8787`（demo 容器，12-07 后无 run），与 Tier0 实际运行体（launchd 8790）不是同一个；改为 `host.docker.internal:8790` 并给 collector 加 `host-gateway`。zeus 侧把 org run 接到 `ConcurrencyMetrics`（task id 作 branch key、runtime 作 executor 标签，review 停车算 completed）。`b-014` 真跑后 Prometheus 七条查询全部有 series：`zeus_up=1`、`in_flight=0`（peak 1）、`queue/refused=0`、`completed rate>0`、`auriga failure_rate=0`、`auriga p95=10453ms`；Loki 同段时间内有启动与 run 日志。七面板截图 + 查询读数：`infra/ops/evidence/t0-m4-2026-12-11/`（`zeus-panels.png` 为拼图） | `infra/ops/otel/collector-config.yaml`、`infra/ops/docker-compose.yml`、zeus `1ba5d10` | 2026-12-11 |
| OB-11 | zeus 抓取目标随端口规范回到 8787 | done | p1 | self | zeus 常驻实例按 `bayjf/ports.json` 的块归属从 8790 迁回 8787（8780–8789 是 zeus 的块，8790 属 model-hub；代码 `DEFAULT_HTTP_PORT` 与 nudge 默认都已是 8787）。collector 的 `zeus` job 同步改 `host.docker.internal:8787`，`docker compose up -d --force-recreate otel-collector` 后 `zeus_up=1`，其余六条查询仍有 series，指标没有断档。同时把 compose 里「launchd on the host (8790)」的注释改掉，免得下一个人按注释去 8790 找服务 | `infra/ops/otel/collector-config.yaml`、`infra/ops/docker-compose.yml` | 2026-12-15 |
<!-- /tier:todos -->

### 已完成（历史）

- [x] **commerce-os / growth-os 指标接入** — 2026-11-22 完成；两仓新增 `GET /metrics`，
  collector 增两个 scrape job，看板 19 → 26 面板，服务不可达告警增两项；已端到端现测。

> 状态主入口。开工前先读；每完成一个工作单元立即更新（已完成划掉、待办保留）。
> 组件/配置/启动细节以 `README.md` 为权威，本文件只记录交接信息（进度 + 下一步 + 阻塞）。



## 文档地图

- 文档入口：`docs/README.md`。
- 待办入口：本文件 `## 待办登记（标准）`。

## 归档惯例

- 最近 5 条变更保留在本文件；更早记录滚入 `docs/handoff-archive-YYYY-MM-DD.md`。
- 归档文件冻结只读，不再追加新决策。

## Current state（2026-11-22）

- **仓库**：`github.com/bayernjf/argus` 的 `infra/ops/` 目录（Argus Ops 模块，2026-12-04 由原 `observability` 仓并入）。
- **形态**：本地可观测性栈（集中式 Grafana），全容器方案为主用、主机二进制 fallback 备用。
  全部 loopback 绑定、稳态零外部网络调用、零外部费用。
- **组件**：otel-collector（OTLP + 指标 scrape）、tempo（trace 存储，保留 7 天）、
  prometheus（指标后端）、grafana（看板 + 告警）、loki（日志存储，保留 7 天）、
  alloy（容器日志采集，走 Docker API）。

## 阶段进度（1–9 全部闭环，明细见 README）

- ✅ 阶段 1：collector + tempo 容器上线，`smoke-test.sh` PASS。
- ✅ 阶段 2：zeus + agent-world 接 OTLP trace（各仓内联 + 统一 env 契约）。
- ✅ 阶段 3：loom backend 接官方 Python OTel SDK（1.45.2，零 instrumentation 全家桶）。
- ✅ 阶段 4：agent-world `/metrics` 经 collector 转 Prometheus。
- ✅ 阶段 5：Grafana「Tier0 可观测性总览」看板（默认数据源 Prometheus + Tempo）。
- ✅ 阶段 6：Grafana 内置告警三条规则，接触点默认本地假接收端。
- ✅ 阶段 7：loom + atlas 指标接入；看板 8 → 13 面板；两处 Grafana 11 告警求值坑已修。
- ✅ 阶段 8：zeus 决策运行时接入（zeus 新增 `GET /metrics` Prometheus 文本面；
  看板 13 → 19 面板）；已端到端现测，非配置推断。
- ✅ 阶段 9：commerce-os + growth-os 指标接入（两仓各新增 `GET /metrics`；
  看板 19 → 26 面板；服务不可达告警增加两项）；已端到端现测，非配置推断。
- ✅ 阶段 10：model-hub + growth-agent + ops-console + agent-ops 指标接入
  （四仓各新增 `GET /metrics`，collector 增 `model-hub:8791` / `orchestrator:8790` /
  `ops-console:3022` / `host.docker.internal:3737`，看板 26 → 42 面板，不可达告警增
  `modelhub_up` / `growth_agent_up` / `ops_console_up` / `agent_ops_up`）；
  已端到端现测，四个 `*_up` 均抓到样本。

## 最近变更 / Recently shipped

- **2026-12-05 · ops-console 通知失败告警改为增量口径**：44 条 failed 均为历史账本（2026-10-23～11-19；本地 fake webhook 未启动或 SSRF guard 拒绝 loopback），不是当前业务失败；告警从累计 `failed > 0` 改为 `delta(...[5m]) > 0`，只报近 5 分钟新增，持续 1m。本地 `.env` 补 `OPS_NOTIFY_ALLOW_PRIVATE_HOSTS=true` 并启动 3023 假接收端，测试通知 delivered HTTP 200。
- **2026-12-05 · commerce 产品标签统一**：collector 将 `commerce-os` / `growth-os` / `growth-agent` / `ops-console` 四个 job 合并为 `job_name=commerce`，四个 target 用 `component` 区分；blackbox-http / blackbox-route 的 `service` 统一为 `commerce`，新增 `component`。看板 `Service` 变量收敛为 6 个产品，`Trace Service` 单独按组件名映射；`tier0-service-down` 改为按产品计数，探针告警按 `service + component + route` 分组；移动看板同步。验证：`up{exported_job="commerce"}` 四条组件均 1；`blackbox-http` 9 个 target、`blackbox-route` 18 个 target 均可达；`smoke-test.sh` PASS；Grafana 18 个顶层 panel、14 条告警规则。
- **2026-12-05 · apollo 退役后的采集清理**：`apollo` 从 Prometheus blackbox、OTel collector、告警 regex、总览看板（含 Apollo 行与 4 个面板）、移动看板、runbook 全部移除；服务端点 10 → 9，`service` 变量去 apollo。成本面板去掉 `apollo_usage_cost_usd`；`tier0-service-down` 不再等 apollo 目标。验证：`docker compose config -q`、看板 JSON 解析、`smoke-test.sh` PASS（trace 可查回）；Grafana 已加载 18 个顶层 panel，`Service` 变量 6 个产品选项（commerce 聚合四个组件端点），14 条告警规则无 apollo。另将 compose 项目名固定为 `observability`，`docker compose up -d` 直接复用现有容器与数据卷，不再因目录名与旧项目名不一致而冲突。commerce 四端点当时先在看板层按 `commerce` 聚合；底层标签统一随后由 OB-05 完成。

- **2026-12-02 · 逐路由探针 + 移动看板**：`blackbox-route` 探测 9 个在跑服务的 18 条 health/read 路径；panel 91「逐路由 HTTP 探针」与 `tier0-mobile`（390px 单列 6 面板）；告警 11 → 14 条（route down/5xx/slow）。实测 18/18 `probe_success=1`，Grafana 三条新规则 `health=ok`。口径：边缘合成探针，不冒充应用内真实流量 5xx；真实 RED 仍只有 agent-world/loom。

- **2026-11-22 · 阶段 9 收口**：commerce-os / growth-os 指标接入集中式栈。
  - commerce-os `GET /metrics` 输出 9 个聚合族；growth-os `GET /metrics` 输出 10 个聚合族；
    端点均不要求 bearer，且不暴露明细。
  - collector 增 `commerce-os:8787` / `growth-os:8788`；两仓 compose 服务接入 `tier0-net`。
  - 看板新增 7 面板（id 20–26），Trace 下移到 `y=76`；不可达告警增
    `commerce_up` / `growth_up` 两个 `absent` 项。
  - 证据：`up{exported_job="commerce-os"}=1`、`up{exported_job="growth-os"}=1`；
    `commerce_up=1`、`growth_up=1`；Grafana 26 面板；新面板查询取到
    commerce GMV 2697 / 净额 899、growth leads 1 / due 0 / drafts 1；
    不可达告警表达式 0、active alerts 0。
  - 门禁：commerce-os 192 tests、growth-os 229 tests；两仓 typecheck/lint/build/
    migration 检查全绿。
  - 修复：按标签拆分面板去掉 `vector(0)` 兜底，避免指标存在时多出空标签 `{} = 0` 序列。
- **2026-11-27 · 阶段 10 首片（model-hub）**：model-hub 指标接入集中式栈。
  - model-hub `GET /metrics` 输出 10 个聚合族（`modelhub_*`，含 usage calls/tokens/
    cost_micros 按 `model × billing_source` 分组 + projects/providers 计数）；端点无鉴权、
    不暴露 prompt 内容/key/项目 id。
  - collector 增 `model-hub:8791`；看板新增 4 面板（id 27–30），Trace 下移到 `y=82`；
    不可达告警增 `modelhub_up` 一个 `absent` 项。
  - 门禁：model-hub 49 文件 / 425 tests 全绿、typecheck 0、lint 0。
  - ✅ 端到端现测：`modelhub_up{exported_job="model-hub"}=1`，Prometheus 取到样本。
- **2026-11-27 · 阶段 10 第二片（growth-agent）**：growth-agent 指标接入集中式栈。
  - growth-agent `GET /metrics` 输出 14 个聚合族（`growth_agent_*`：任务按 status/type、
    API 调用与成本按 provider、webhook 按 source×result、channel failure、GSC 快照计数）；
    端点无鉴权，不暴露 task id / PR ref（仓库 URL）/ decision id / delivery id / 错误文本。
  - growth-agent compose `orchestrator` 加入 `tier0-net`；collector 增 `orchestrator:8790`；
    看板新增 4 面板（id 31–34），Trace 下移到 `y=88`；不可达告警增 `growth_agent_up`。
  - 门禁：growth-agent 49 文件 / 472 tests 全绿、typecheck 0、lint 0、`docker compose config` OK。
  - ✅ 端到端现测：`growth_agent_up{exported_job="growth-agent"}=1`，Prometheus 取到样本。
- **2026-11-27 · 阶段 10 第三片（ops-console）**：ops-console 指标接入集中式栈。
  - ops-console `GET /metrics` 输出 5 个聚合族（`ops_console_*`：up/uptime/timestamp +
    通知投递账本按 event×status 计数 + 总数）；端点免鉴权，不导出 decision id /
    deep link / webhook URL / error text。
  - ops-console compose 加入 `tier0-net`；collector 增 `ops-console:3022`；看板新增
    4 面板（id 35–38），Trace 下移到 `y=94`；不可达告警增 `ops_console_up`。
  - 门禁：ops-console 38 文件 / 273 tests 全绿、lint 0、`astro check` 0（fnm v22.23.4）、
    build 通过、`docker compose config` OK。
  - ✅ 端到端现测：`ops_console_up{exported_job="ops-console"}=1`，Prometheus 取到样本。
- **2026-11-27 · 阶段 10 第四片（agent-ops）**：agent-ops 指标接入集中式栈。
  - agent-ops `GET /metrics` 输出聚合族（`agent_ops_*`：任务/运行按 status、返工、
    usage tokens/cost、按 runtime/role 分组），复用 `KernelStore.getMetrics()` 快照；
    端点免鉴权，不导出 repo 路径/prompt/内容；`GET /api/metrics` 业务 JSON 保持不变。
  - agent-ops daemon 新增可选 `AGENT_OPS_HOST`（默认 `127.0.0.1` 保持原安全姿态，
    接入 collector 时显式设 `0.0.0.0`）；collector 经 `host.docker.internal:3737` 抓取
    （agent-ops 无容器化，daemon 裸跑 macOS host）；看板新增 4 面板（id 39–42），
    Trace 下移到 `y=100`；不可达告警增 `agent_ops_up`。
  - 门禁：agent-ops 70 文件 / 792 tests 全绿、typecheck 0（本仓无 lint script）。
  - ✅ 端到端现测：daemon 以 `AGENT_OPS_HOST=0.0.0.0` 起后
    `agent_ops_up{exported_job="agent-ops"}=1`，Prometheus 经 `host.docker.internal:3737`
    取到样本；验证后已停 daemon（未留后台进程）。

## 阻塞 / 外部依赖

| 项 | 说明 |
|---|---|
| 真实告警 webhook URL | 未定义，属外部凭据/渠道，本地无法完成 |
| 其余组件指标接入 | 非阻塞；apollo 已退役，当前 6 个产品 / 9 个运行时组件均已接入；commerce 四组件共享 `exported_job="commerce"`，用 `component` 区分 |

## 备注

- 本仓不承载业务功能，无测试基线；验收口径为 `smoke-test.sh`（trace 端到端）+ 各阶段现测记录。
- 分级清单（`bayjf/docs/PROJECT-TIER-CONVENTION.md` §4）为本仓 Tier 0 归属权威。