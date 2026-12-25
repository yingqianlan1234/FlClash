# IrisClash 四期交付报告：设置硬域全迁移

基线：`6b07f9d03`（分支 `iris-r3-import`）。按任务书顺序 `02 → 01 → 04 → 03` 逐域迁入新设置外壳 + `IrisConfigCanvas`，每域完成即提交，并同步更新 [SETTINGS_INVENTORY.md](SETTINGS_INVENTORY.md) 与 [test/views/settings_inventory_test.dart](test/views/settings_inventory_test.dart)。

---

## 02 核心与网络（序号 069–118，共 50 项）

- **提交号**：`36da3f60b`（`feat(settings): migrate domain 02 core and network to IrisConfigCanvas`）
- **迁移项数**：50 / 50 项全部迁入新设置外壳 + `IrisConfigCanvas`（`IrisDotCanvas`），无语义变更、无遗漏：
  - `118`（`mode` 出站模式，生效 `U`）：在 `ToolsView` 02 域新增 `_OutboundModeItem`，复用 `patchClashConfigProvider` 与 `changeOutboundMode`。
  - `102–117`（DNS 覆盖 16 项，生效 `A`）：扩展 `IrisConfigCanvas` 支持可选 `banner`，将 `OverrideView`（`_OverrideList` 与空状态）迁入 `IrisConfigCanvas` / `IrisDotCanvas`，`DnsView` 沿用 `DnsOverrideKey.normalProfileKeys` 全部 15 个覆盖键与 `dnsOverrideKeys`。
  - `075–101`（请求、入站、连接、核心与核心覆盖 27 项）：`GeneralView` 迁入 `IrisConfigCanvas`，`UserAgentsView` 保留拖拽排序并接入 `IrisDotCanvas`；`allowLan`（086）、`externalController`（087）沿用三期顶部安全边界带标注。
  - `069–074`（桌面出站接口与 TCP 保活、Linux `routingMark` 6 项，生效 `A`）：在 `GeneralView` 的桌面端新增 `outbound` 分组，复用原 `InterfaceNameModeItem`、`InterfaceNameItem` 与 `outboundItems`；旧 `NetworkListView` 待 01 域全迁后再退场。
- **保留旧入口条目**：无（0 项）。
- **库存与验证覆盖**：
  - `SETTINGS_INVENTORY.md` 新增 `状态` 列，02 域 50 项全部标记为 `已迁`。
  - `test/views/settings_inventory_test.dart` 扩展断言 02 域状态及新壳可达性（`ToolsView` → `Outbound mode`、`DnsView`、`GeneralView`、`UserAgentsView` 及其 `IrisConfigCanvas` / `IrisDotCanvas` 呈现）。
  - 验证通过：`flutter analyze --no-fatal-infos`（0 error / 0 warning）；`flutter test` 运行 `settings_inventory_test.dart`、`tools_test.dart`、`dns_view_test.dart`、`general_config_test.dart`、`user_agents_test.dart`、`external_controller_secret_test.dart`、`home_tools_test.dart` 及全部 `test/lint/` 共 129 项全绿；`dart format --language-version=3.10` 零差异。

---

## 01 连接与接管（序号 001–068，共 68 项）

- **提交号**：`ff2829f99`（`feat(settings): migrate domain 01 connection and takeover to IrisConfigCanvas`）
- **迁移项数**：64 / 68 项迁入新设置外壳 + `IrisConfigCanvas` / `IrisDotCanvas`，4 项保留原生托盘入口，零语义变更、无遗漏：
  - `001–008`、`016–041`（Android VPN 8 项、桌面系统代理 5 项、TUN 开关/私有路由/Android TUN 6 项、桌面 TUN 覆盖 15 项）：`NetworkListView` 迁入 `IrisConfigCanvas`，并退场已迁入 02 域的出站接口与保活分区；`TunSection` 的桌面覆盖列表沿用 `OverrideSection` + `appTunOverrideSpec`（覆盖全部 `TunOverrideKey`）。
  - `009–015`、`061–064`（Android 访问控制 11 项）：`AccessView` 接入 `IrisDotCanvas`，完整保留高性能列表（`itemExtent: 72`）、权限引导、智能选择与剪贴板导入/导出。
  - `042–045`（自动运行与按需连接 4 项）：在 `ToolsView` 01 域新增 `autoRunSwitch()` 与 `OnDemandView` 入口，`OnDemandView` 接入 `IrisDotCanvas`；同步从 `GeneralView` 退场已全部迁走的 `startupAndBackground` 旧分区。
  - `046–060`（Tailscale 15 项）：`TailscaleView` 迁入 `IrisConfigCanvas`，`TailnetView` 接入 `IrisDotCanvas`，保留全部连接、登录/登出、设备与出口节点、入站端口与代理选择行为。
- **保留旧入口条目（4 项）**：
  - `065–068`（桌面托盘：`显示窗口`、`启动停止`、`复制环境变量`、`退出`）：属于操作系统桌面托盘原生菜单操作，非设置页画布控件，保留在桌面托盘原生入口，清单状态标为 `保留旧入口`。
- **库存与验证覆盖**：
  - `SETTINGS_INVENTORY.md` 更新 01 域全部 68 项状态（64 项 `已迁`，4 项 `保留旧入口`）。
  - `test/views/settings_inventory_test.dart` 扩展断言 01 域状态及新壳可达性（`ToolsView` → `NetworkListView`、`OnDemandView`、`TailscaleView`、`AccessView` 及其 `IrisConfigCanvas` / `IrisDotCanvas` 呈现）。
  - 验证通过：`flutter analyze --no-fatal-infos`（0 error / 0 warning）；`flutter test` 运行 `settings_inventory_test.dart`、`tools_test.dart`、`network_config_test.dart`、`tun_view_test.dart`、`access_test.dart`、`tailscale_view_test.dart`、`tailnet_status_test.dart`、`tailnet_sign_in_test.dart`、`general_config_test.dart`、`on_demand_test.dart` 及核心 lint 测试全绿；`dart format --language-version=3.10` 零差异。

---

## 04 数据与隐私（序号 579–667，共 89 项）

- **提交号**：`aa21b17a1`（`feat(settings): migrate domain 04 data and privacy to IrisConfigCanvas`）
- **迁移项数**：72 / 89 项迁入新设置外壳 + `IrisConfigCanvas` / `IrisDotCanvas`，17 项保留业务页内嵌入口，零语义变更、无遗漏：
  - `579–589`、`634–636`（备份与恢复 14 项）：`BackupAndRestore` 迁入 `IrisConfigCanvas`，保留本地备份/恢复、WebDAV 绑定/连通性/文件名/远程备份与恢复及 `restoreStrategy`。
  - `590–595`、`637`（日志与诊断 7 项）：`openLogs`（`logCaptureSwitch`）、`LogsView`（含 `logLevel`、日志筛选、导出日志）、`ServiceStatusSheet`、`MemoryDetailSheet`、`RequestsView(entry: RequestsEntry.dns)` 均由 `ToolsView` 04 域统一承载；从 `GeneralView` 退场已收口至 04 域的 `logsAndDiagnostics` 旧分区。
  - `596–615`、`638–660`（HTTP 捕获、MITM 与模块 43 项）：`_CaptureSettings` 与 `MitmOptionsView` 迁入 `IrisConfigCanvas`，`MitmModulesView` 接入 `IrisDotCanvas`；`MitmEnableItem`（597）继续由顶部安全边界带标注。
  - `616–623`（开发者选项 8 项）：`DeveloperView` 迁入 `IrisConfigCanvas`，完整保留开发者开关与全部 7 项调试/清理操作。
- **保留旧入口条目（17 项）**：
  - `624–633`（请求 / 用量 / 概览：`hideIp`、`usagePeriod`、`segment`、`filters`、`order`、`conditions`、`facets`、`tableColumnWidths`、`serviceOrder`、`disabledServices`）与 `661–667`（请求 → 筛选：`status`、`conditions.field`、`conditions.value`、`conditions.excludes`、`conditions.match`、`facets.kind`、`facets.value`）：均为请求列表、用量图表与概览卡片的实时交互视图状态、列宽与筛选条件，依赖业务页上下文就地操作，无法在设置画布中无损表达；保留在原业务页入口（其中服务状态、DNS 查询与 HTTP 捕获亦可直接从 04 域索引进入），清单状态标为 `保留旧入口`。
- **库存与验证覆盖**：
  - `SETTINGS_INVENTORY.md` 更新 04 域全部 89 项状态（72 项 `已迁`，17 项 `保留旧入口`）。
  - `test/views/settings_inventory_test.dart` 扩展断言 04 域状态及新壳可达性（`ToolsView` → `BackupAndRestore`、`_CaptureSettings`、`MitmOptionsView`、`MitmModulesView`、`DeveloperView` 及其 `IrisConfigCanvas` / `IrisDotCanvas` 呈现）；同步更新 `test/pages/home_tools_test.dart` 直接在 `ToolsView` 切换 `Logcat`。
  - 验证通过：`flutter analyze --no-fatal-infos`（0 error / 0 warning）；`flutter test` 运行 `settings_inventory_test.dart`、`tools_test.dart`、`developer_view_test.dart`、`mitm_modules_view_test.dart`、`general_config_test.dart`、`home_tools_test.dart` 及核心 lint 测试全绿；`dart format --language-version=3.10` 零差异。

---

## 03 当前配置（序号 119–578，共 460 项）

- **提交号**：`be007d043`（`feat(settings): migrate domain 03 current profile to IrisConfigCanvas`）
- **迁移项数**：439 / 460 项迁入新设置外壳 + `IrisConfigCanvas` / `IrisDotCanvas`，21 项保留业务页内嵌入口，零语义变更、无遗漏：
  - `119–139`、`531–536`（订阅配置、编辑与扩展 27 项）：`ProfilesView` 与 `ExtendView` 接入 `IrisDotCanvas`，`EditProfileView` 迁入 `IrisConfigCanvas`（保留 `ErrorBanner`）。
  - `140–248`、`537–544`、`576–578`（自定义配置组/规则/提供者/DNS/NTP/Sniffer/TUN 及快速编辑 120 项）：`CustomProfileView` 接入 `IrisDotCanvas`，`_MoreSectionsView`、自定义规则编辑器（`rules.dart`）与 `_SniffView`（`sniffer.dart`）迁入 `IrisConfigCanvas`；`DnsView.profile`、`NtpView`、`SnifferView`、`TunView` 通过共享基类 `OverrideView` 统一运行在 `IrisConfigCanvas` / `IrisDotCanvas`。
  - `249–257`、`545–572`（地理资源与配置资源 37 项）：`ResourcesView` 接入 `IrisDotCanvas`，`ProfileResourcesView` 迁入 `IrisConfigCanvas`，下辖全局规则、脚本、本地节点、规则提供者、过滤器、图标集全部可达。
  - `258–512`（本地节点全量 251 个 `ProxyField` + 4 个基础字段，共 255 项）：`CustomProxiesView` 与 `EditCustomProxyView` 接入 `IrisDotCanvas`，255 项协议字段零增删、零语义变更。
- **保留旧入口条目（21 项）**：
  - `513–526`（概览 / 节点 → 显示与编辑：`dashboardWidgets`、`dashboardSlots`、`statusCardStyle`、`statusCardExitAddress`、`memoryTrend`、`type`、`sortType`、`layout`、`iconStyle`、`cardType`、`hideTimeoutProxies`、`sidebarExpanded`、`editorLineWrap`、`editorFontSize`）、`527–530`（节点 / 桌面托盘：`selectedMap`、`currentGroupName`、`unfoldSet`、`测速`）与 `573–575`（概览 → 布局编辑：`irisOverviewModules`、`导入旧布局`、`重置布局`）：均为概览页、节点页、代码编辑器和托盘的实时视图/布局/测速/选节点状态，依赖业务页上下文就地交互，无法在设置画布中无损表达；保留在原业务页与托盘入口，清单状态标为 `保留旧入口`。
- **库存与验证覆盖**：
  - `SETTINGS_INVENTORY.md` 更新 03 域全部 460 项状态（439 项 `已迁`，21 项 `保留旧入口`），全表 710 项 `待迁` 清零。
  - `test/views/settings_inventory_test.dart` 扩展断言 03 域状态及新壳可达性（`ToolsView` → `ProfilesView`、`ResourcesView`、`ProfileResourcesView`、`CustomProxiesView`、`EditCustomProxyView` 及其 `IrisConfigCanvas` / `IrisDotCanvas` 呈现，总长 589 行，满足 ≤600 行限制）。
  - 验证通过：`flutter analyze --no-fatal-infos`（0 error / 0 warning）；`flutter test` 运行 `settings_inventory_test.dart`、`tools_test.dart`、`sniffer_view_test.dart`、`ntp_view_test.dart`、`tun_view_test.dart`、`dns_view_test.dart` 及全部 `test/lint/` 全绿；`dart format --language-version=3.10` 零差异。

---

## 全量汇总与最终 HEAD

| 域 | 总项数 | 已迁 | 已移除 | 保留旧入口 | 待迁 | 提交号 |
|---|---:|---:|---:|---:|---:|---|
| 02 核心与网络 | 50 | 50 | 0 | 0 | 0 | `36da3f60b` |
| 01 连接与接管 | 68 | 64 | 0 | 4 | 0 | `ff2829f99` |
| 04 数据与隐私 | 89 | 72 | 0 | 17 | 0 | `aa21b17a1` |
| 03 当前配置 | 460 | 439 | 0 | 21 | 0 | `be007d043` |
| 05 界面与系统（三期） | 43 | 39 | 4 | 0 | 0 | 三期已完成 |
| **合计** | **710** | **664** | **4** | **42** | **0** | — |

- 代码 HEAD：`be007d043`
- 含本报告的最终 HEAD 紧随 `be007d043` 之后提交（`docs(settings): record phase four delivery report`），可通过 `git log -1 --format=%H -- PHASE_R4_REPORT.md` 读取。
- 核对：`pubspec.yaml` 两处 `build_assets: true` 已还原，工作区干净（仅剩未跟踪的任务书与启动脚本）。
