# IrisClash 三期交付

分支 `iris-ui`，基线 `d914084dd`。仅本地提交，未推送。编译、运行和平台验收由留白在 VM 完成。

## 清单与范围

[设置入口清单](SETTINGS_INVENTORY.md) 共 710 行，按旧入口下的字段或操作计数，含 251 个 ProxyField 字段。三期 43 项中保留 39 项、移除 4 项。四期 667 项保留原页面和生效路径。

| 域 | 项数 | 本期处理 |
|---|---:|---|
| 01 连接与接管 | 68 | 保留网络、访问控制、Tailscale 等旧页 |
| 02 核心与网络 | 50 | 通用、DNS 等沿用原编辑器 |
| 03 当前配置 | 460 | 配置、资源、自定义字段沿用原入口 |
| 04 数据与隐私 | 89 | 保留日志、备份、抓包和开发者等入口 |
| 05 界面与系统 | 43 | 迁移清单第 668 至 710 项，含退役项 |

普通配置 DNS 可覆盖 15 项，自定义配置开放全部 31 项。自动运行和按需连接会改变连接行为，证书检查和延时测试超时走运行时补丁，日志、统计和开发者选项也留在旧页。热键只迁移绑定界面，各动作仍调用原功能。

## 实现对照

- `lib/views/tools.dart` 按五域编号展示，顶部安全边界带标出敏感操作并沿用原开关。01 至 04 继续打开旧页，更多工具按需构建。启动项在原通用页仍可访问。回退单域时可直接改回原入口，未新增全局切换开关。
- `lib/views/config/iris_config_canvas.dart` 统一点阵背景、安全区域与列表滚动。索引、主题、启动与后台、热键、关于使用该画布。语言保留原选择器，声明沿用原展示方式。
- 05 保留跟随系统、浅色、深色、纯黑、系统字体、字号、悬浮导航、标签动画、玻璃、侧栏模糊与图标填充。减少动态跟随系统，基线未见独立全局密度或减少动态开关。启动与后台复用开机启动、静默启动、退出最小化、Android 最近任务和通知停止、macOS 托盘速度单色等原控件，沿用平台条件。关于页保留更新渠道和检查更新。
- 删除 `theme_color.dart`、`widgets/palette.dart`、配色预设、编辑入口、选择器状态、导出和相关文案。主题模型不再读取或写出 `primaryColor`、`primaryColors`、`colorStyle`、`schemeVariant`。在 `lib/database/migration.dart` 升级到第 10 版时检测旧字段并重存，保存失败不推进升级标记。保留底层主题接口与默认回退色，网站色板测试改用独立夹具。
- `lib/ui/iris_bottom_bar.dart` 在悬浮和停靠模式均用双位编号、点阵刻度、选中图标填充和横向移动的墨条定位。360 毫秒弹簧曲线带轻微回弹，系统减少动态时直接定位。保留点击、横拖松手选页、键盘激活、读屏标签和选中语义，并传递敏感状态与更新提示。首页沿用原四路由，主题预览同步，桌面顶栏未改。

## 核对与待验

- 逐文件复核手写变更的类型、导入和调用点，核对生成差异。脚本核对本地相对路径、fl_clash 和锁定版本 prism_ui 的导入与导出目标，清单编号连续，七份 ARB 各 1586 个非元数据键且集合相同。生成文件检查及 `git diff --check d914084dd` 通过。
- 本机没有 Flutter 和 make。仓库检查脚本默认格式检查失败，缺少项目包配置时独立 Dart 使用 SDK 默认语言版本。按 pubspec 下限 3.10 格式化后，`dart format --language-version=3.10 --output=none --set-exit-if-changed` 检查全部 43 个新增或修改的 Dart 文件，零差异。注释密度门禁未运行。
- 依照 WCAG 相对亮度公式计算 Iris 实色。浅色底 FFFFFF、F2F3F5、E9ECF0 上主字、次字和错误标记最低对比度分别为 15.82、6.07、8.69。深色底 1D2024、0B0C0E、15171A、000000 上分别为 14.99、6.44、9.83。未验证实际渲染、透明叠加和动态状态。
- 模型在仓库外用独立 Dart 和锁定生成器生成，隔离环境以同名三值枚举代替 Flutter ThemeMode。七语文案用 Flutter 3.50.3 的 gen_l10n 源码，适配外围文件系统、日志和清单读取后生成。模板含 Material 本地化委托变化。VM 请初始化子模块，运行 `flutter pub get`、`flutter gen-l10n` 和 `dart run build_runner build` 对照产物，避免环境差异带来编译问题。
- VM 需运行 `flutter analyze --no-fatal-infos` 和受影响的 Flutter 测试。重点看 `test/views/settings_inventory_test.dart` 的清单、编辑器规格和枚举覆盖，`test/views/tools_test.dart` 的入口、画布及跳转，迁移和主题测试的旧值清理，以及 `test/widgets/navigation_shell_dock_test.dart` 与首页测试的路由、徽标、拖动和减少动态。清单断言和部分页面跳转不能证明 710 行逐项实机可达。需在对应平台检查条件入口、旧配置升级持久化、小屏大字号、读屏、横拖与滚动冲突和帧耗时。本机未运行应用、分析器或 Flutter 测试。

## 本地提交

- `579ac8bb` docs(settings): inventory legacy settings and activation paths
- `efa53c52` feat(theme): retire custom palettes and discard legacy color settings
- `a0034ec6` feat(settings): index five domains and share the Iris configuration canvas
- `885c8279` feat(navigation): replace mobile glass dock with numbered spring indicator
- `65589ad3` chore(l10n): regenerate settings labels for seven locales
- `7a6b4513` style(settings): add dot grid and safety boundary ruler
- `95e572fa` test(settings): reconcile field coverage and check reduced motion
- `37bd6f1c` style(settings): format changes for Dart language version 3.10
- 最后一笔仅提交本报告，标题为 `docs(settings): record phase three delivery and VM checks`。

代码 HEAD 为 `37bd6f1c`。含报告的最终 HEAD 用 `git log -1 --format=%H -- PHASE_R3_REPORT.md` 读取，避免在提交内容中自引用哈希。
