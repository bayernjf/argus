# observability 看板 UX 评审（2026-12-01）

> 范围：`grafana/dashboards/tier0-overview.json`（42 个 panel）、`grafana/provisioning/alerting/rules.yml`、`README.md`。
> 方法：`ui-ux-pro-max`（Charts & Data、导航、可访问性）、`redesign-existing-projects`（信息层级/内容真实）。
> 边界：observability 没有自定义前端，界面是 Grafana；本次评审 Grafana 看板的信息架构与告警可操作体验，不评价 Grafana 自身控件。

## 结论

总览看板覆盖 10 个有指标接入的 Tier 0 服务，42 个 panel 从 HTTP/延迟/Run/成本/订单/线索/模型调用到 Trace，数据面完整；但它是**一条 110+ 网格单位的长滚动页**，没有按服务分组、没有看板变量/链接、没有运行手册入口。告警规则也只覆盖“服务不可达 + agent-world 5xx/失败率”，其他服务的错误率/延迟没有对应规则。作为“值班第一屏”，需要先解决“我在看哪个服务、出问题下一步去哪”。

## 发现

| 编号 | 优先级 | 问题 | 证据 | 影响 | 建议 | 验收 |
|---|---|---|---|---|---|---|
| OB-01 | P2 | 42 个 panel 无分组/无行折叠，单页过长 | `tier0-overview.json` 的 `gridPos.y` 从 0 到 100+；panel 标题靠“agent-world/loom/atlas…”手工前缀区分；无 `row` panel | 值班者需长滚动才能找到服务；服务间边界不清；移动端几乎不可用 | 按服务建 `row` 并默认折叠非核心；首屏只留“全局健康/失败/成本/活跃 Run”；每服务 row 内放存活、错误、延迟、业务指标 | 首屏 1 屏内看到全部服务健康摘要；展开单个服务看细节 |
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
