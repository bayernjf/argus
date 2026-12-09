# observability 看板 UX 评审（2026-12-01）

> 范围：`grafana/dashboards/tier0-overview.json`（43 个 panel）、`grafana/provisioning/alerting/rules.yml`、`README.md`。
> 方法：`ui-ux-pro-max`（Charts & Data、导航、可访问性）、`redesign-existing-projects`（信息层级/内容真实）。
> 边界：observability 没有自定义前端，界面是 Grafana；本次评审 Grafana 看板的信息架构与告警可操作体验，不评价 Grafana 自身控件。

## 结论

总览看板覆盖 10 个有指标接入的 Tier 0 服务，43 个 panel 从 HTTP/延迟/Run/成本/订单/线索/模型调用到 Trace，数据面完整；但它是**一条 110+ 网格单位的长滚动页**，没有按服务分组、没有看板变量/链接、没有运行手册入口。告警规则只覆盖“服务不可达 + agent-world/loom 5xx/延迟 + 少量业务积压”，其余服务的 HTTP 错误/延迟没有对应规则。作为“值班第一屏”，需要先解决“我在看哪个服务、出问题下一步去哪”。

## 发现

| 编号 | 优先级 | 问题 | 证据 | 影响 | 建议 | 验收 |
|---|---|---|---|---|---|---|
| OB-01 | P2 | 42 个 panel（当前 43）无分组/无行折叠，单页过长 | `tier0-overview.json` 的 `gridPos.y` 从 0 到 100+；panel 标题靠“agent-world/loom/atlas…”手工前缀区分；无 `row` panel | 值班者需长滚动才能找到服务；服务间边界不清；移动端几乎不可用 | 按服务建 `row` 并默认折叠非核心；首屏只留“全局健康/失败/成本/活跃 Run”；每服务 row 内放存活、错误、延迟、业务指标 | 首屏 1 屏内看到全部服务健康摘要；展开单个服务看细节 |
| OB-02 | P2 | 没有看板变量与服务筛选 | `templating.list` 为空（`jq` 输出无变量） | 无法只看某个服务/环境；复用性差 | 增加 `service`/`env` 变量；panel 查询用变量过滤；默认 `All` | 选择单个服务后所有 panel 只显示该服务 |
| OB-03 | P2 | 没有运行手册/排障链接 | 看板 `links: []`；panel 无 `links` | 告警后值班者不知道 runbook、日志、Trace 入口 | 每个服务 row 加 runbook/日志/Trace 链接；告警 annotations 加 `runbook_url` | 从 panel/告警一键跳到对应排障文档 |
| OB-04 | P2 | 告警覆盖不均，值班心智负担高 | `rules.yml` 仅 3 条：全部服务抓取失败、agent-world 5xx、agent-world Run 失败率；loom/atlas/zeus/commerce/growth/model-hub 无独立错误率/延迟规则 | 非 agent-world 服务故障只能靠“抓取失败”发现；5xx 但被抓取时可能漏 | 按服务补 5xx 速率、P95 延迟、队列/积压阈值；统一 severity/label；避免每个服务复制粘贴，抽模板 | 每个有 HTTP 指标的服务至少有 5xx + 延迟两条规则；告警含服务名/阈值/runbook |
| OB-05 | P2 | “存活” panel 与“服务不可达”告警语义重复但不一致 | 多个 `stat` panel 标题“xx 存活”；告警用 `absent(up)` 判断抓取失败；agent-world 无 `up` 指标（注释说明用 `http_requests_total` 兜底） | 看板显示“存活”但告警可能因指标缺失误报/漏报；值班者不信任 | 统一存活定义：有 `up` 用 `up`，无 `up` 用 `absent(http_requests_total)`；panel 与告警同源；标注“无 up 指标”的服务 | 看板存活与告警状态一致；无“绿但告警”矛盾 |
| OB-06 | P2 | 单位/精度不统一，跨服务比较困难 | 部分 panel 标题 `(req/s)`、`(ms)`、`(s)`、`(CNY)`、`(USD)`；延迟单位 ms 与 s 混用 | 值班者需心算换算；跨服务对比易误读 | 统一延迟 ms、金额按币种单独 panel 或统一换算标注；panel 描述写口径 | 同类指标单位一致；panel 描述含口径 |
| OB-07 | P2 | 没有“最近变更/部署”标注 | `annotations` 仅 Grafana 内置，无部署事件 annotation | 故障时无法快速关联发布 | 接入部署 annotation（CI/CD 打点）；看板显示发布标记 | 发布后看板出现 annotation；可与告警时间对齐 |

## 正面证据

- 看板覆盖广：HTTP 速率/5xx/延迟分位、Run 终态、失败、成本、活跃 Run、各服务业务指标、最近 Trace。
- 告警规则有 `noDataState: NoData`、`execErrState: Error`、`for` 防抖，避免瞬时抖动。
- README 明确端口、数据源置备、告警接触点与重启 grafana 的注意事项。
- `tier0-overview.json` 是文件式置备，可版本化 review。

## 建议实施顺序

1. **OB-01 分组/首屏**：值班第一屏最影响效率。
2. **OB-03 runbook 链接 + OB-04 告警覆盖**：从“看到”到“能处理”。
3. **OB-02 变量**：多服务/多环境复用。
4. **OB-05/OB-06/OB-07**：语义一致、单位、发布标注。

## 待确认

- 值班主入口是 Grafana 总览还是 ops-console？若是 ops-console，Grafana 应作为深挖入口，OB-01 的分组可按“异常优先”而非“服务平铺”。
- 告警是否允许按服务复制规则？若服务数量继续增长，应抽规则模板/生成器，避免 10 份手写 YAML。

## 修复记录（2026-12-02）

| 编号 | 状态 | 实现 | 运行时验收 |
|---|---|---|---|
| OB-01 | 完成 | 看板重构为「全局健康 / 异常」展开行 + 10 个默认折叠服务 row；全局行含 10 服务 `up` 表、不可用数、5xx、活跃 Run/在途分支、USD 成本、最近 Trace | 1440×1000 首屏可见全部 10 个服务健康状态；展开 zeus 行后 6 个 panel 在行下正常渲染 |
| OB-02 | 完成 | `Service` custom 变量，`All` 为 10 服务正则；所有服务查询改用 `exported_job=~"$service"` | `?var-service=zeus` 下健康表只剩 zeus，5xx/成本/活跃按 zeus 求值 |
| OB-03 | 完成 | 看板顶部 `Tier0 Runbook` / `Open ops-console` / `Explore traces`；每个服务面板带 Runbook 与服务锚点，首个面板带 Explore traces；新增 `docs/runbook.md` 10 服务排障入口 | 链接 URL 指向 `docs/runbook.md#agent-world` 等真实标题锚点；ops-console 链接改为实际运行端口 3022 |
| OB-04 | 完成（范围内） | 告警从 3 条扩到 11 条：服务不可达、agent-world/loom 的 5xx 与 P95、Run 失败率、zeus 队列、ops-console failed 通知，以及 blackbox HTTP 探针的 down/5xx/延迟三条；统一 `severity` 标签与 `runbook_url`/`threshold` 注解 | Grafana `/api/v1/provisioning/alert-rules` 返回 11 条；Prometheus 逐条求值成功；`tier0-http-probe-down` 因 agent-ops 探针失败进入 firing，`tier0-service-down` 因 agent-ops up=0 进入 firing |
| OB-05 | 完成 | 看板「Tier0 服务健康」与「不可用服务数」统一用 `up{exported_job=~"$service"}`；`tier0-service-down` 同源 `count(up==0)`，并单列 collector 抓取失败 | 看板 10 服务状态与 `up` 一致：agent-ops 0、其余 1；告警 active 与看板一致，不再用 agent-world 的 `http_requests_total` 兜底造成「绿但告警」 |
| OB-06 | 完成 | loom 延迟 panel 由秒换算为 ms，标题改 `P50/P90/P99 (ms)`；金额 panel 保留 CNY/USD 分币种；每 panel 增加 description（口径/单位/窗口） | 全部 Prometheus 指标 panel 的查询在 Prometheus instant query 求值成功（TraceQL 单独校验）；全局成本表达式修复空向量串联，当前读出 0.884965 USD |
| OB-07 | 完成 | dashboard annotation `Deployments` 按 `deploy` 标签；新增 `scripts/mark-deploy.sh` | 实际写入 annotation id 87（tags `deploy,observability,2026-12-01`），`/api/annotations?dashboardUID=tier0-overview` 可读回 |

### 第六轮收口：Tempo 表格化 + HTTP 探针（2026-12-02）

- **Tempo**：panel 8 由 `traces` 改为 `table`，查询仍是 TraceQL `{ resource.service.name =~ "$service" }`，`limit=20`。表格列为 Trace ID / Start time / Service / Name / Duration，Trace ID 自带 Grafana internal link 到 Explore trace 视图。运行时 `?var-service=loom-backend` 返回最近 6 小时 trace，`pageerror` 0。
- **HTTP 探针**：新增 `blackbox` 容器（`prom/blackbox-exporter:v0.25.0`）与 `prometheus.yml` 的 `blackbox-http` job，探测 10 个 Tier0 服务的 `/metrics`，输出 `probe_success`、`probe_http_status_code`、`probe_duration_seconds`；新增看板 panel 90「HTTP 探针（全服务）」与 3 条告警。10 个探针 target 全部 `up`，其中 agent-ops 因宿主 daemon 未运行而 `probe_success=0`，与 `up=0` 一致。
- **验收**：`docker compose config -q` 通过；Prometheus `blackbox-http` 10 个 target 均被 scrape；Grafana 看板 43 panel；`/api/v1/provisioning/alert-rules` 11 条；`tier0-http-probe-down` 对 agent-ops firing。

### 历史保留与当前边界

- `agent-ops` 当前为宿主 daemon 未运行，`up=0` 是真实状态；未为通过验收而启动它。因此 `tier0-service-down` 在本次验收中为 active，这是看板/告警同源后的正确结果。
- 应用内 5xx 仍只覆盖 agent-world 与 loom-backend，因为当前只有这两个服务暴露 `http_requests_total` 与 HTTP histogram；其余 8 个服务的应用内 RED 尚未补齐。第七轮新增的 `blackbox-route` 用边缘合成探针覆盖 9 个在跑服务的 18 条关键读路径，能发现路由级 5xx/超时，但不是应用内真实流量。
- `tier0-ops-notify-failed` 在验收时读到 44 条 failed 通知（历史累计），规则处于 Pending→将触发；这是真实业务积压，不是测试数据。
- 最近 Trace 面板已从 `traces` 面板改为 `table` 面板，直接走 Tempo 前端 TraceQL 查询；Trace ID 带 Grafana 内置 internal link，可点开 Explore trace 视图。`traces` 面板在 Grafana 11.4 走 backend QueryData，而该实例的 Tempo 后端只支持 traceId/serviceMap，对 `traceql/traceqlSearch/search` 全部返回 `unsupported query type`；未升级 Grafana，也未伪造数据。
- 看板未做移动端专用布局；Grafana 自身在窄屏会横向滚动，本次验收按 1440×1000 值班桌面。（已由第七轮收口：新增 `tier0-mobile` 单列看板，390×844 实测。）

### 第七轮收口：逐路由探针 + 移动看板（2026-12-02）

- **逐路由探针**：`blackbox` 新增 `http_route` 模块与 `blackbox-route` job，探测 9 个在跑服务的 18 条关键读路径（每服务 health + read 各一条）；200/401/403 视为通过，401/403 是预期鉴权，5xx/连接失败才失败。Panels 90/91 用 `labelsToFields + merge` 合并标签列，panel 91 展示服务/路由/通过/耗时/HTTP 状态；新增 `tier0-route-probe-down/5xx/slow` 三条告警。
- **移动看板**：新增 `tier0-mobile`（6 面板单列：不可用服务、路由失败数、全局 5xx、服务健康、逐路由状态、值班入口），390×844 实测无 `No data`、无横向整页滚动；桌面总览顶部加「移动值班视图」链接。
- **实测**：`blackbox-route` 18 个 target 全部 `probe_success=1`（18/18）；状态码 200×13、401×5，均符合预期；Grafana 看板 API 可读回 panel 91 与 mobile 6 面板；告警 API 返回 14 条，三条新规则 `health=ok`、`state=inactive`；overview 底部与 mobile 390px 截图均无 `pageerror`。
- **口径边界（不掩盖）**：逐路由指标来自边缘合成探针，不等于应用内真实流量 5xx 速率；真实应用内 RED 仍只有 agent-world、loom-backend 两服务，其余 8 个服务没有 `http_requests_total` / HTTP histogram。本轮把「逐路由覆盖」做到可观测、可告警，但不把 `probe_*` 冒充业务请求量。

- **提交**：`feat(obs): add per-route probes and mobile dashboard`。
