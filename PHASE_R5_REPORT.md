# 五期代码侧验收

## 1. 覆盖率核实与小补

五期起点为 `iris-ui` 的 `4900a7040`。仓库无 PHASE_R5_NOTES.md，按任务书摘录采用留白 VM 数据。排除 generated、lib/l10n、.g.dart、.freezed.dart 后总计 90.40%，pages 为 63.21%（地板 71%），其余组通过。任务书记载 CI #57 已过，未沿用 #53 的异口径数字。总线 75% 与 14 组地板均未改。

只新增 `test/views/dashboard/iris_readings_test.dart`，对应 `lib/views/dashboard/iris_readings.dart`（补前 62 行，3.2%）。六例组件测试覆盖：

- 空请求和无分组时的标题与无数据提示。
- 110 条中只取最新 100 条，空规则计入窗口但不排名，按频次降序，89、90、150 dp 分别显示 1、3、5 行。
- 指定测速 URL 下 99、100、299、300 ms 和负值的分桶，排除零值、缺测及组外节点。
- 断开、连接中、已连接各一例，核对版本、核心名、状态文案及毫秒到时分秒的转换。

未改生产逻辑、pages 或既有断言。本机缺 Flutter 和 Dart，未运行依赖解析、分析、测试或覆盖率统计，补后实测待第 4 节回填。

## 2. 清旧拼装

**本节删除 0 项。** 对照一期前至四期末的文件变化，扫描工作树 1173 个 Dart 文件（含测试和生成文件）中的声明与标识符，再用 `git grep -nw` 查候选项并核对调用处。未发现符合「迁移遗留的设置拼装且全仓零引用」的页面、组件或函数。未初始化的 Concord、prism_ui 子模块内部未扫描。没有改动生产文件或库存。

| 核查项 | 处置依据 |
|---|---|
| `networkOptionsItems`（lib/views/config/network.dart:536） | **待裁决，保留**。生产侧已拆分，test/views/network_config_test.dart:244 仍调用。删除会使测试无法编译。后续如退场需先把原断言迁到真实分区。 |
| `NetworkListView`、`NetworkOptionsSection` | tools.dart:535 仍挂载前者，network.dart:631 仍挂载后者，承载 01 域桌面 TUN。 |
| `outboundItems`、`autoRunSwitch`、`logCaptureSwitch` | general.dart:464、tools.dart:297、178 分别复用，入口仍有效。 |
| `SectionsView`、`SettingTextCard` | config/mitm_certificate.dart:518、profiles/custom/icon.dart:289 等仍使用。 |
| `theme_color.dart`、`widgets/palette.dart` | 对照基线已在前期删除，本期不重复计数。 |
| `optionMenuItems`、`extractIrisRegionCode` | 基线已存在的记录筛选与标签工具，非迁移遗留设置拼装，留在原处。 |

逐行统计 SETTINGS_INVENTORY.md，710 项中已迁 664、已移除 4、待迁 0。保留的 42 项为 065–068、513–530、573–575、624–633、661–667，原托盘与业务页代码全部保持原样。
