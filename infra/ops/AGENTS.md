# AGENTS.md — Argus Ops

本仓库是 000mycodes Tier 0 的**本地可观测性栈**：OTel Collector、Tempo、Prometheus、
Grafana、blackbox exporter，全部本地容器、loopback 绑定、稳态零外部网络调用。
组件、启动、看板和验收细节以 `README.md` 为权威。

## 先读

1. `README.md`：组件、端口、启动、看板、告警、验收。
2. `../../handoff.md`：仓根唯一活跃待办入口；`handoff.md`：本模块详情与完成记录。
3. `docs/README.md`：本仓文档地图。
4. 值班/故障处理：`docs/runbook.md`。
5. 全局规范：
   - 文档：`../../../bayjf/docs/DOC-CONVENTION.md`
   - Git / 提交：优先读本地 `../../../bayjf/docs/GIT-CONVENTION.md`；远程/CI 兜底读 [GitHub](https://github.com/bayernjf/bayjf/blob/dev/docs/GIT-CONVENTION.md)。
   - Tier：`../../../bayjf/docs/PROJECT-TIER-CONVENTION.md`

## 硬约束

- 所有服务默认只绑定 `127.0.0.1`；不要把端口暴露到公网。
- 保持稳态零外部网络调用、零外部费用；新增外部依赖必须先写清退出路径。
- 改 `docker-compose.yml`、看板 JSON、告警规则后运行 `./smoke-test.sh`。
- 改 Grafana 告警规则后必须 `docker compose restart grafana`；看板 JSON 10s 热加载。
- 不提交 `.env`、凭证、数据卷、`tempo/bin/` 二进制和运行日志。
- 提交信息用英文 Conventional Commits；原子提交；在 `dev` 分支工作，不直接改 `main`。

## 常用命令

```bash
docker compose up -d          # 起本地可观测性栈
./smoke-test.sh               # 阶段 1 验收：发 trace 并从 Tempo 读回
curl -u admin:admin http://127.0.0.1:8711/api/health
docker compose down           # 停止，保留数据
docker compose down -v        # 清空数据卷（谨慎）
```

## 文档规则

- 文档入口是 `README.md` 与 `docs/README.md`。
- 运行手册放 `docs/runbook.md`；评审放 `docs/ui-ux-review-YYYY-MM-DD.md`。
- 新文档按 `DOC-CONVENTION.md` 命名；完成工作后更新 `handoff.md` 的状态、证据和 `updated`。
