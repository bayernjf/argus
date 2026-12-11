# Handoff — argus

- 更新日期：2026-12-09
- 复核：2026-12-09 核对 `dev`/`main`：`main` 仍在 `a8166db` 发布点；`dev` 已追加 Argus Ops 的 agent-world 退出与 OTLP 端口修复；M4 结论未变
- 当前阶段：M4「内部 Alpha」已完成（2026-11-22）。448 px / 1 fps 的 3 目标 active OCR 4h 平均 5.92%；豆包真实 OCR、隐私检查、D03/D04 诊断实机通过，D01/D07 由单测覆盖。M3 已完成并合入 `main`，merge `0b33a53`；M4 已通过 PR #12 合入 `main`，merge `195d986`；通知随 PR #14 合入 `main`，merge `33d37e8`，并完成本机系统通知投递验证；M5 按“只自用”暂缓。
- Tier：0（2026-12-04 由 Tier 2 升入）

## 待办登记（标准）

> 本段是本产品唯一活跃待办入口；详细背景见下方原有章节。
> 最近同步：2026-12-11

<!-- tier:todos v1 -->
| id | title | status | priority | owner | next | evidence | updated |
|---|---|---|---|---|---|---|---|
| AR-01 | 真实使用观察与误报/漏报收集 | planned | p3 | self | 按实际客户端加 Profile，持续收集误报/漏报；观察项，不按 blocker 计 | `handoff.md` 下一步 | 2026-12-03 |
| AR-02 | M5 签名 / 公证 / 分发 | planned | p3 | self | 继续冻结；需要第二台机器或他人使用时再开 | `handoff.md` 下一步 | 2026-12-03 |
| AR-03 | 窗口关闭 / 显示器休眠等边界修复 | planned | p3 | self | 按实际遇到的问题再修；按需项，不按 blocker 计 | `handoff.md` 下一步 | 2026-12-03 |
| AR-04 | 待拍板：SLA / 多显示器 / App Store / 正式名称 | planned | p3 | owner | 逐项拍板；后置 | `handoff.md` 待拍板 | 2026-12-03 |
| AR-05 | 自定义 Profile 本地文件 | planned | p3 | self | 把 Profile 从内置映射扩到本地配置文件（版本字段 + 损坏隔离回退）；需要接新客户端现场调参时再做，当前只给自用 1 个 profile，优先级低 | `docs/04-功能点清单.md` FR-12 | 2026-12-09 |
| OB-02 | 真实告警渠道（Argus Ops） | planned | p3 | owner | 后置：Grafana 默认本地假 sink；owner 提供飞书/微信/Slack webhook 覆盖 `GRAFANA_ALERT_WEBHOOK_URL`；模块详情见 `infra/ops/handoff.md` | `infra/ops/docker-compose.yml` 本地假 sink | 2026-12-04 |
<!-- /tier:todos -->

## 文档地图

- 文档入口：`docs/README.md`。
- 待办入口：本文件 `## 待办登记（标准）`。

## 归档惯例

- 最近 5 条变更保留在本文件；更早记录滚入 `docs/handoff-archive-YYYY-MM-DD.md`。
- 归档文件冻结只读，不再追加新决策。

## 当前状态

- 仓库骨架：Swift Package，`ArgusCore` library + `Argus` executable + `ArgusCoreTests`；Package.swift 已升到 swift-tools 6.0（Swift 6 语言模式，与 AGENTS.md 对齐）。
- UI：SwiftUI Dashboard 接入 `DashboardStore`（@MainActor @Observable，docs/02 预定模块）；「Add target」打开 `WindowPickerSheet`；卡片显示真实窗口信息与内存缩略图（scaledToFit 整窗可见）。
- M1a `.app` bundle：`scripts/make-app.sh` 组装 `build/Argus.app`（bundle id `com.bayernjf.argus`，Info.plist 含 `NSScreenCaptureUsageDescription`；优先使用本机自签 `Argus Dev` 身份，缺失时回退 ad-hoc，`ARGUS_SIGN_IDENTITY` 可覆盖）。
- M1b 窗口枚举与权限：`WindowEnumerator`（SCShareableContent → `CaptureWindowInfo` 过滤）+ `PermissionManager`（CGPreflight/CGRequest，激活时热更新）；被拒时 picker 内提供「Open System Settings」+「Retry」，不崩溃。
- M1c 真实帧捕获：`ScreenCaptureSession`（`SCContentFilter(desktopIndependentWindow:)`、2 fps、960 宽比例输出、queueDepth 3、仅内存保留最新帧）；`DashboardStore` 管会话生命周期并以 250ms 轮询把帧喂给卡片；卡片显示 LIVE · 2 FPS / CONNECTING / CAPTURE ERROR 状态；窗口关闭通过 `CGWindowList` 复核转为 `WINDOW CLOSED`（M2c 起可自动重建），权限撤销以失败态呈现，不崩溃。
- Picker 去重：已监控窗口在列表中排除、`addTarget` 防重复兜底、移除后下次枚举恢复；全部合格窗口被监控时空列表给独立提示。
- M2a 目标持久化与重启恢复：`PersistedTarget` / `TargetFile`（版本 1，未知版本拒读）+ `TargetFileStore`（`~/Library/Application Support/Argus/targets.json`，原子写，损坏文件隔离为 `targets.corrupt-*.json`）+ `TargetRestorer`（严格不猜）。
- M2a 上限与状态：硬上限 3（`TargetLimits`），超限时 Add 置灰、picker 内提示；恢复失败的目标显示 `NEEDS WINDOW`，卡片内「Re-select window」/右键菜单可重新绑定，不新增第 4 张卡。
- M2a 顺手修：`CaptureFrame.targetID` 之前是会话内随机 UUID，与卡片无关；现在由 `DashboardStore` 传入卡片 id。窗口存在性检查从「每目标每轮询一次 CGWindowList」改为「每轮询一次共享快照」。
- M2b 点击切换：`AccessibilityWindowActivator` + `WindowMatchPolicy`；点击缩略图按 bundle 收集所有同名实例的 AX 窗口并读取标题、先匹配后激活。唯一匹配或单窗口才 raise；多候选/无候选不激活应用，避免跳错窗口；AX 未授权时只激活应用，顶部 banner 提示授权。Accessibility 请求由状态栏「Enable exact switching」显式触发，不在点击卡片时弹系统框。
- M2c 生命周期：`CaptureState` 增加 `paused` / `windowClosed`；暂停停流并保留最后一帧（卡片标注 PAUSED），恢复优先绑定原窗口、失效才走严格唯一匹配；窗口关闭后每 10 秒枚举一次，仅在同 bundle 唯一可用窗口时自动重绑，多候选继续等待；暂停、移除、重绑与启动中的竞态均有守卫，不挂载过期 SCStream。布局最小宽度 900→600，状态条用 `ViewThatFits` 在窄窗隐藏提示；新增 `scripts/soak.sh` 采样 CPU/RSS 供 3 目标 30 分钟 soak 使用。
- 核心逻辑：`ReplyPhase` / `ReplyActivity` / `ReplyCompletionDetector`；`CaptureWindowInfo` 过滤与映射、目标恢复纯逻辑均有单测覆盖。
- M3 核心：新增 `ReplyObservation`、`ReplyProfile` / `NormalizedRect`、`LumaGrid`；`ReplyCompletionDetector` 增加 `phaseChangedAt`、observation 重载、settling 重开；`unknown` 清 settle 但保留 generating 历史。`ReplyProfile.generic`：settle 1.0s、OCR 0.5s、changeThreshold 0.005、confidence 0.6、`controlROI=nil`，避免正文 “stop” 被当控件。
- M3 信号：每目标一个 `ReplySignalAnalyzer` actor；160×160 灰度帧差、SHA-256 文本指纹（不保留正文）、Vision `.fast` 本地 OCR、OCR 按“首帧/失败恢复/画面变化 + 间隔”节流；`AXStopControlProbe` 仅查绑定进程、唯一标题、enabled Stop-like `AXButton`，最多 600 节点/深度 8，`nil`=不可测量。
- M3 融合：AX/视觉 Stop 为 true 直接 generating；文本变化 0.95；OCR 不可用降 0.45 走 unknown；文本稳定 + 小视觉变化置信 0.7，防止 spinner/光标期误完成；纯稳定 0.9。
- M3 Dashboard：每目标 `replyProfiles`/`detectors`/`analyzers`/`lastDetectionAt`；0.25s 取帧、检测最多 0.5s 一次；回写前复核 generation/live/未暂停；暂停、移除、关窗清理检测状态；卡片 footer 两行 `State <relative>` / `Frame <relative>`；hint 改为 “M4: frame diff + OCR · diagnostics local-only”。
- M4 诊断（已实机验证）：新增 `DiagnosticReport` / `DiagnosticsStore` / `DiagnosticsView`；记录每目标 FPS、检测耗时、最近状态转换与 D01–D08 错误码；`Copy diagnostics` 只复制脱敏文本，不含截图、OCR 正文或窗口标题。2026-11-22 实机验证 `D03_UNKNOWN`（关闭 fixture A）与 `D04_ACTIVATION`（点击已关闭目标的切窗按钮）；D01/D07 由 `DiagnosticsStoreTests` 覆盖。`swift test` 76 tests / 0 failures。
- 本地通知：新增 `Sources/Argus/Notifications/ReplyNotifier.swift`，在 `DashboardStore.setPhase` 进入 `Completed` 时发 macOS 本地通知；正文只含目标应用名，不含窗口标题或 OCR 正文。`ReplyNotifierTests` 2 项覆盖文案脱敏与空名称回退。2026-11-22 实机 fixture A `Streaming→Completed` 后，系统日志出现 `Adding notification request` 与 `Added notification request: [ hasError: 0 ]`，NotificationCenter 记录 `alertStyle: banner` 并加入历史；因截图/录屏使 `displayShared`，banner 被系统静音，证据 `build/notify-runtime-20261122.log`。
- App 图标：用户选定方向 B（字母 A 与眼睛负形）。1024 母版 `Resources/AppIcon-1024.png` 生成 `Resources/AppIcon.icns`，`scripts/make-app.sh` 通过 `CFBundleIconFile=AppIcon` 打进 bundle；Dock 实测图标正常。方向 A「全视之眼」与方向 C「三窗监控」保留在 `Resources/Brand/`，分别供品牌符号/加载动画与游戏/IP 插画使用。
- M4 最终 4h soak：16:11:07–20:11:25，Argus PID `84290` 全程不变；480 samples / 239.8 分钟，CPU avg 5.92%、median 5.90%、P95 6.80%、max 7.30%；RSS avg 102.3 MB（91.6–122.9 MB）；48/48 相位采样 3/3 Streaming，0 NO_WINDOW。日志 `build/soak-20261122-161107.log`、`build/soak-cputime-20261122-final3.log`、`build/soak-phase-20261122-final3.log`。
- M3 fixture：`Fixtures/ArgusChatProbe.swift` + `Fixtures/PhaseSampler.swift` + `scripts/build-m3-fixtures.sh`；A/B/C 三个合成 bundle，场景 `normal/stall/stallAx/static/blink`；事件日志只记生命周期标签与时间戳。
- 文档：docs/02 检测章节为 M3 实际实现；docs/03 M3 标为完成；docs/04 FR-04 verified、FR-12 已改为 planned（本地 Profile 文件延后，见 AR-05）；docs/05 ADR-014；docs/06 证据刷新到 M3；docs/08 R-01/R-02/R-13/R-14 更新。

## 历史验收与证据（已归档）

- M1–M4 的实机验收记录、证据清单与 2026-11-21 事故记录已于 2026-12-09 移入
  [`docs/handoff-archive-2026-12-09.md`](docs/handoff-archive-2026-12-09.md)（冻结只读）。
- 当前结论与关键读数见 `## 当前状态`；需要原始读数、截图路径或逐条验收明细时查归档。

## 最近变更（6 条）

1. 2026-12-11 `ops`：T0-M4 接通——collector 抓取目标从 demo 容器 `zeus:8787` 改为 launchd 真身 `host.docker.internal:8790`（加 `host-gateway`），zeus 把 board-card org run 接进 `ConcurrencyMetrics`；`b-014` 实跑后 6 面板全部有 series（auriga p95 10453ms、failure 0），launchd 日志经 Alloy file tail 进 Loki。详见 `infra/ops/handoff.md` OB-09/OB-10。
2. 2026-12-10 `ops`：日志链路入栈——`loki` 3.5.0 + `alloy` v1.6.1（Docker API 读容器 stdout）、collector 加 `logs` pipeline、Grafana 加 Loki 数据源与 TraceID 派生字段；`smoke-test.sh` 增日志段并 PASS（34 容器入索引）。
3. 2026-12-09 `ops`：agent-world 退出监控（告警 14→11）、抓取目标改容器真名；顺带修复 `a1417d4` 造成的 OTLP 内部端口回归，`smoke-test.sh` PASS。
4. 2026-12-09 `a8166db`：`dev` 合入 `main` 发布，两分支同点。
5. 2026-12-09 `fc15143`：FR-12 改为 planned 并新增 AR-05，PRD 记录延后范围。
6. 2026-12-09 `2e25cf6`：模块 handoff 改名 Argus Ops、修证据路径、OB-02 去重。

## 未接线

- 真实客户端 Target Profile：豆包工作视觉 Profile 已接入并通过（`ReplyProfileRegistry.doubaoWork`）；AX 增强不可用；ChatGPT/Claude/Cursor 的 ROI、control ROI、settleDuration、阈值延后 M4；未知 bundle 继续回退 `ReplyProfile.generic`。
- 最小化窗口的 SCStream 行为（docs/02 开放问题，M4 soak 记录）。
- 签名、公证、DMG/ZIP 与内测分发（M5；bundle 已就绪，签名身份方案已定）。

## 下一步

1. 只做自用价值：真实使用观察、误报/漏报收集、按实际客户端加 Profile。
2. 通知已完成本机投递验证；换新机器或重置通知权限后，首次启动仍需在系统弹窗允许，拒绝后可在系统设置里重新开启。
3. 补窗口关闭/重开、显示器休眠/锁屏等按实际遇到的问题再修。
4. M5 签名/公证/分发继续冻结，等需要给第二台机器或他人使用时再开。

## 已拍板（2026-11-21）

- 单次最多监控 3 个目标；M4 soak 有数据后再评估放宽。
- 重启恢复严格不猜：同 bundle 只有唯一可用窗口才自动绑定，多候选一律 `NEEDS WINDOW` 交回用户。
- 首版客户端矩阵推到 M3 再定；M2 验收只要求任意真实窗口。
- 激活先匹配再激活；多候选或无候选不激活应用；AX 缺失只做应用级切换并明示降级（ADR-012）。
- 窗口关闭是恢复态不是终态：后台每 10 秒重试，严格唯一匹配才重绑；暂停目标不参与重建（M2c 默认）。
- `one-code` 仅作借鉴评估，2026-11-22 结论为暂不实施；先专注 Argus 自身，未来按 `docs/09` 的触发条件复核。未引入任何依赖或代码。
- M3 验收：接受“合成 fixture + 豆包工作真实视觉链路”；AX 增强与 ChatGPT/Claude/Cursor 标定延后 M4（2026-11-22）。

## 待拍板

- 完成检测的误报/漏报阈值与可接受延迟（M3 已按 owner 口径接受；正式 SLA 留 M4）。
- 多显示器 / Space 下激活优先级与行为（M2c/M4 实测，不猜）。
- ChatGPT/Claude/Cursor 矩阵是否作为 M4 退出条件。
- 是否走 Mac App Store；当前默认 Developer ID + 公证。
- 产品正式英文名/中文名是否保持 Argus。
