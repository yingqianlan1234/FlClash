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

## 3. 回退演练（只读）

- BASELINE_R1.md 记录的开工前基线与 `git rev-parse e1b37b81^` 一致，为 `9dadd35ee4c30fc767d2018d6a76860d24cb14e8`。五期开工时本地与 origin/iris-ui 均为 `4900a70404b401f83ff3f8b9f6b0e702d9f8f090`。
- 演练时本地 iris-ui HEAD 为 `7fc00694fffb992d4536c12d60d88ebea9062c9f`，含补测 `619169ac`。基线是其祖先，区间 35 个提交，0 个合并。随后还有本节及清单两个文档提交。收尾后在该交付版本用 `git rev-parse iris-ui` 读取最终 SHA，预期区间 37 个提交。
- 仅检查历史和范围，未切分支、未执行 revert，未验证运行时数据兼容性。下列方案二选一，限干净的独立检出，先确保 tip 是本次交付，避免带入后续工作。整个区间包括期间的文档与非设置改动。

共同核对（在 iris-ui 上）：

```bash
base=9dadd35ee4c30fc767d2018d6a76860d24cb14e8
tip=$(git rev-parse iris-ui)
git status --short
git merge-base --is-ancestor "$base" "$tip"
git rev-list --count "$base..$tip"
git rev-list --count --merges "$base..$tip"
```

预期状态为空、祖先检查成功、计数 37 和 0。任一不符先停。仅查看旧版时从基线建临时分支，原分支不动：

```bash
git switch -c inspect-before-r1 "$base"
git diff --exit-code "$base" HEAD
git switch iris-ui
```

如需保留历史并生成回退提交，从交付点另建分支。范围排除基线、包括交付提交，逆序撤销。冲突时用 `git revert --abort` 中止。暂存树须与基线一致才提交：

```bash
git switch -c revert-r1-r5 "$tip" &&
git revert --no-commit "$base..$tip" &&
git diff --cached --exit-code "$base" &&
git commit -m 'revert(settings): restore the pre-R1 tree' &&
git diff --exit-code "$base" HEAD
```

## 4. 全量回归清单（留白 VM 回填）

使用本次交付的干净检出，在仓库根目录依次执行。以下均待实测。保留 setup 和 native 两处 build_assets 为 true，准备 Flutter 3.50.x、Rust、Concord 指定的 Go 和 C 编译器。环境阻塞单列，勿将旧 lcov 当成本轮结果。

| 步骤 | 命令 | 预期 | 实测 |
|---|---|---|---|
| 版本 | `git rev-parse HEAD`、`git log -1 --format=%H -- PHASE_R5_REPORT.md` | 均为本次收尾 SHA | 待填 |
| 环境 | `git submodule update --init --recursive && make doctor && flutter pub get` | 子模块就绪、工具链可用、依赖解析成功 | 待填 |
| 格式 | `dart format --output=none --set-exit-if-changed test/views/dashboard/iris_readings_test.dart` | 0 处变更 | 待填 |
| 分析 | `flutter analyze --no-fatal-infos` | 无错误、警告 | 待填 |
| 补测 | `flutter test test/views/dashboard/iris_readings_test.dart` | 6 例通过，无布局异常 | 待填 |
| 设置 | `flutter test test/views/settings_inventory_test.dart test/views/tools_test.dart test/views/network_config_test.dart test/pages/home_tools_test.dart` | 五域入口、库存、网络分区与首页导航测试通过 | 待填 |
| 全套含 lint | `dart run tool/test.dart -- --reporter expanded --coverage` | 常规套件通过，生成本轮 coverage/lcov.info，记录首轮计数及隔离重跑文件和结果 | 待填 |
| 门禁 | `dart run tool/check_coverage.dart coverage/lcov.info 75` | 总计 ≥75%，14 组齐全且逐组达标，记录总计、views 和 pages | 待填 |
| 慢测 | `flutter test --run-skipped --tags slow test/views/usage_bars_test.dart` | 补跑默认跳过的慢测，全部通过 | 待填 |
| 收尾 | `git diff --exit-code 4900a7040 HEAD -- lib SETTINGS_INVENTORY.md tool/check_coverage.dart && git status --short` | 生产代码、库存、门禁与五期起点一致，无意外改动 | 待填 |

单文件复算（在成功生成本轮覆盖率后执行），预期比 3.2% 明显提升。记录命中行、总行、百分比和未命中行，不另设门槛。

```bash
awk -F '[:,]' '
  /^SF:/ { active = ($0 ~ /lib\/views\/dashboard\/iris_readings\.dart$/) }
  active && /^DA:/ { total++; if ($3 > 0) hit++; else print "miss", $2 }
  END { if (!total) exit 1; printf "%d/%d %.2f%%\n", hit, total, 100*hit/total }
' coverage/lcov.info
```

单文件实测：待填。门禁地板（%）为 core 76、database 81、ui 97、widgets 82、features 81、models 67、providers 73、common 74、manager 68、views 66、enum 86、pages 71、plugins 67、lib 20。若 VM 缺套件或 pages 仍低于地板，保留失败输出并补记同一提交的 CI 结果。旧 #57 仅作历史参照。

本机仅完成源码与 Git 核查。check_changed 的 generated-files 检查通过，缺 dart、flutter、make，未执行格式化检查、分析、测试和 Make 注释密度检查。真机矩阵与出包不在本期。
