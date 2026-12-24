# IrisClash 界面重构 · 第一轮

分支 `iris-ui`，基线 `4b0dd12c`。已提交，未推送。变更限于视觉、图标资产及本报告。未改 core、配置解析、状态提供器、路由、订阅逻辑、测试断言或棘轮。路径中带 providers 的两个页面文件仅替换操作图标。

## 页面变化

| 页面 | 本轮落点 |
| --- | --- |
| 应用入口、启动错误 | 移除包裹整个应用的 ColorFiltered 和矩阵。正常入口和错误页共用 irisScheme。头像、地区旗帜、二维码、用户色样不再被全局滤镜改色。 |
| 侧栏、底栏、顶栏 | 沿用 NavigationSidebar 和底栏原布局、选中动画、显示条件。导航改用 Neon 同源轮廓，选中指示、标签与背景取新色板。共享 Scaffold 加强常规 pageTitle，紧凑栏保留 headline。搜索、关闭、展开和选择操作共用图标适配。 |
| 概览与仪表盘 | 首页沿用 20 边距、24 分段和响应式双栏。使用 Prism Divider，出口有延迟时显示信号，配置行改为文档图标，未知出口地区使用定位标记。控制、上下行、配置警告、服务状态统一取色。 |
| 代理 | 节点名用强调 subheadline，类型用 footnote 和弱文字，延迟用表格数字 caption1。卡片用 md，列距复用 proxyGridSpacing，测速改用表盘。固定与定位保留各自含义。 |
| 订阅、配置、资源 | 订阅卡用 lg，标题 headline，更新时间和副标题用明确弱文字，时间用表格数字。添加、同步、导入、编辑、复制和导出沿用原动作。资源列表通过共享行和操作栏生效。 |
| 连接、用量 | 概览收紧行间隔，详情头和列表副文统一层级。上下行图标只用于流量，表格排序箭头保持原义。HTTP、连接状态和 IP 质量改用语义色。 |
| 日志 | 桌面表格水平内距 12，表头与行使用 md，时间、来源用 footnote。手机行保留原筛选、标签和展开路径。日志与连接复用 RecordTone。 |
| 规则和高级配置 | 规则目标改用强调 footnote，标签与目标间距 12，保留等宽字体。直连、拒绝和错误区分灰阶与赭红。脚本、规则、图标集、模块、提供者与用户代理等共用添加入口样式。 |
| 工具、设置、主题 | 共用 ListItem 默认间距 12，保留显式覆盖和 Prism 前缀对齐。选择卡强调当前值。外观、内核、设置、关于更换图标。明暗和纯黑预览应用 Iris 色板，选色器仍展示原始色样。 |
| 关于、备份、快捷键、编辑器 | 关于页直接显示 72 的母版图标，去掉二次底板，压缩标题和版本组间距。备份反馈、关闭和查找控件使用共享状态与图标。其余页面通过共享主题、列表和栏继承，无新增页面或入口。 |

## 主题与对比度

`lib/ui/iris_theme.dart` 定义颜色，`lib/manager/theme_manager.dart` 保留原主题缓存入口。尺寸沿用 Prism 的逻辑单位及动态字阶。卡片用 AppCorner 和 AppShape 的连续圆角，分隔线沿用 onSurface 14%。

| 角色 | 石墨 | 纸墨 |
| --- | --- | --- |
| 页面 | #0b0c0e | #f4f5f7 |
| 卡片 | #15171a | #ffffff |
| 分组色 | #1d2024 | #eceef2 |
| 内嵌面与轨道 | #292d33 | #dde1e8 |
| 主文字和操作 | #f4f5f7 | #111214 |
| 次文字和成功 | #b9bec7 | #464c56 |
| 弱文字 | #9ca3af | #505863 |
| 警告文字 | #e49b91 | #8c3b35 |
| 错误 | #ffb7ac | #722820 |
| 选中容器 | #32363c | #d9dfe6 |
| 警告容器 | #382424 | #f7e7e4 |
| 轮廓 | #919aa5 | #646c76 |
| 细边 | #41464e | #c4c9d1 |
| 警告图标 | #b56862 | #8c3b35 |

- 浅色 Prism SurfaceLevel 在纸面和白卡之间交替，深色逐层抬亮。GlyphFills 分连接、数据、设置、系统四档。StatusFills 定义成功、警告、错误和反色前景。纯黑选项沿用 toPureBlack。
- PressSurface 取主墨 4% 悬停、10% 按压墨色。侧栏使用 8% 选中、4% 悬停、6% 按下与主墨指示。开关在内嵌面与主墨轨道、轮廓与反色滑块之间过渡。进度使用主墨和 secondaryContainer。沿用原动效。
- 以源码十六进制值按 WCAG 相对亮度公式计算。页面、卡片、分组、内嵌、选中、警告容器六种实色背景上的最小对比度如下。

| 项目 | 深色 | 浅色 |
| --- | --- | --- |
| 主文字 | 11.14 | 13.97 |
| 次文字 | 6.51 | 6.44 |
| 弱文字 | 4.79 | 5.36 |
| 警告文字 | 5.44 | 5.60 |
| 错误文字 | 7.30 | 7.67 |
| 警告图标对警告容器 | 3.54 | 6.27 |
| 进度前景对轨道 | 12.69 | 14.29 |
| 关闭滑块对轨道 | 4.86 | 4.05 |

深色警告图标沿用定稿赭红，正文提高亮度。结果仅覆盖列出的配色，未测玻璃叠层、禁用态、动画中间帧、纯黑及实际页面像素。

## Neon 资产与对应表

复用已有 flutter_svg，无新依赖。pubspec.yaml 注册 assets/neon/。NeonIcon 继承 GlyphIcon，按 IconTheme 的尺寸、颜色和透明度绘制 SVG。warning.svg 的 CSS 变量换成 currentColor，警告色由主题提供。仅图标内部使用 srcIn 着色。Prism 侧栏、底栏、徽章和部分菜单只接收 Glyph，因此 NeonGlyph 也携带原图的路径、圆点和连续圆角框。此路径保留选中动画，简化细线粗细和多档透明度，无法逐像素还原 SVG。

| 文件名（省略 .svg） | AppGlyphs 字段 | 用途 |
| --- | --- | --- |
| about | info | 关于和信息 |
| add | add | 添加 |
| chevron-down | chevronDown | 展开 |
| close | close | 关闭 |
| connections | connections | 连接和会话 |
| copy | copy | 复制 |
| core | cpu | 内核与版本 |
| dashboard | dashboard | 概览 |
| data-usage | dataUsage | 数据用量 |
| delete | delete | 删除 |
| edit | edit | 编辑 |
| export | export | 导出 |
| import | importFile | 导入 |
| logs | logs | 日志 |
| pin | location | 出口地区 |
| power | power | 电源控制 |
| profiles | profiles | 订阅配置 |
| proxies | proxies | 代理节点 |
| refresh | refresh | 刷新同步 |
| rules | rules | 规则 |
| search | search | 搜索 |
| settings | settings | 设置 |
| signal | signal | 延迟信号 |
| speed-test | speed | 测速 |
| theme | paintbrush | 外观 |
| traffic-down | trafficDown | 下行 |
| traffic-up | trafficUp | 上行 |
| warning | warning | 警告 |


requests 共用 connections，sync 共用 refresh。窗口置顶与节点固定继续用 Prism 图钉。无对应母版的操作保留既有图标。

## 启动资源

母版存于 `assets_source/images/icon/iris.svg`。按 960 画布生成，桌面保留圆角石墨板。使用 librsvg 渲染，位图缩放使用 Lanczos，WebP 无损，ICO 内各档采用 PNG。

| 平台 | 产出 |
| --- | --- |
| Android | mdpi 至 xxxhdpi 普通和圆版各 48、72、96、144、192。TV 各 80、120、160、240、320。Play 图标 512，TV 横幅 320 × 180。 |
| Android 自适应与启动页 | 原自适应入口继续引用前景和底板。背景铺满 #161616，前景共用 7 条矢量路径，去掉外框与光晕。单色层去掉灰面。日夜启动页共用深底和同一前景。移除原光晕、叠层及重复启动矢量。 |
| Windows | runner 及 assets 两份 ICO，各 16、20、24、32、40、48、64、96、128、256。 |
| macOS | 现有 AppIcon.icon 下 art、plate 各明暗两份 1024 PNG，保持深底，外形交由系统蒙版。 |
| Linux 与应用内 | 共用 assets/images/icon.png，1024。未动站点图标、托盘状态、服务通知和快捷方式。 |

## 验证与限制

- 每批运行 tool/check_changed.sh、注释密度、提交消息检查及 git diff --check。可运行的 generated-files、comment-density 通过。对主题职责、NeonGlyph 和共享栏的适配作提交前结构复核，未发现需要另行调整的职责边界。机械资源替换和文档按技能跳过结构审查。
- 本机未找到 oil-ui。按仓库 ui-work 和定稿执行。Prism 子模块未检出，按仓库锁定的 c661c804 从上游取得只读源码核对组件接口。Tree-sitter 解析 62 份改动 Dart 文件未报语法错误，未进行 Dart 类型检查。
- 实际查看 28 枚 SVG 双底渲染、ICO、桌面图、圆版和 TV 横幅。独立解码 15 个 WebP 和两套 ICO 全档，核对尺寸和中心像素。由 Android XML 独立重建矢量，用 CairoSVG 栅格化后测得非透明像素最远半径约 32.47 dp，小于安全半径 33 dp。对照 Play 与 macOS 两套图层合成，缩至 120 后单通道平均绝对差均小于 1。
- 本机缺 Dart 和 Flutter。未运行 flutter pub get、dart format、flutter analyze --no-fatal-infos、flutter test、全套 dart run tool/test.dart、Gradle 编译或各平台构建。未启动应用，页面几何、深浅切换、筛选和空态可见性、触控、帧耗时及真实启动器效果待 CI 或设备验证。未合并 main。

## CI 风险与遗留

| 位置 | 现值、预期及影响 |
| --- | --- |
| test/android_tv_launcher_icon_test.dart 第 46、69 行 | 当前手机和 TV 核心均为 64.8 dp，测试期望 TV 70.12、手机 45.69，且解析器按旧 inset 和矢量结构读取。预计不通过。 |
| 同文件第 81、99 行 | 旧断言要求 halo、art、描边和旧启动比例，定稿使用无光晕闭合路径及共享前景。预计不通过。第 18 行 TV 尺寸已独立核对。 |
| test/common/color_test.dart 第 256–258 行 | 120 和 800 ms 现在分别取 successFill、warningFill，原断言取固定色相 success、warning。非 Iris 测试主题可能不等。负延迟仍取 error。 |
| test/views/mitm_certificate_test.dart 第 297 行 | 原断言取 warning，现取 warningFill。 |
| test/views/mitm_modules_view_test.dart 第 961–962 行 | REJECT 和 DIRECT 原比较 warning、success，现在比较对应主题填充色，可能失败。 |
| test/manager/theme_manager_test.dart、test/views/theme_preview_test.dart、test/views/theme_test.dart | 检查缓存、纯黑、预览布局与色样。应用名仍是 IrisClash，test/common/app_title_test.dart 和 test/tool/app_identity_test.dart 无需调整名称预期。 |
| test/icons/、test/widgets/filled_prefix_icons_test.dart、test/widgets/bar_item_presence_test.dart | 复核原生路径填充、精确类型查找、前缀间距和搜索按钮。NeonIcon 是 GlyphIcon 子类，按精确类型查找可能漏掉它。 |
| test/views/profiles_test.dart、proxies_list_test.dart、logs_view_test.dart、test/widgets/record_feed_list_test.dart | 核对窄屏和大字下重新分配的文本宽度、标签截断及滚动定位。另需跑 test/lint 和受影响的页面、组件测试。 |
| tool/generate_app_icons.dart 第 11、128 行 | 旧生成器仍从 app.svg 构造旧版渐变、光晕和托盘。定稿源是 iris.svg。本轮仅替换视觉资源，直接重跑旧生成器会覆盖新图。test/tool/app_icon_glyph_test.dart、mac_app_icon_test.dart 仍主要检查旧母版生成逻辑，不能证明新图正确。 |
| plugins/prism_ui/lib/banner.dart 第 47–55 行，lib/providers/state/theme.dart 的 windowBlurRequest | 子模块内部成功及警告横幅仍有固定色相，系统窗口模糊仍取原种子色。若要求这些区域也完全灰阶，需要独立适配上述入口。本轮未改子模块或 provider。选色页保留原色样与自定义颜色预览，主界面使用固定灰阶。 |

## 文件清单

按基线比较，A 为新增，M 为修改，D 为移除。包含报告自身。

```text
A	REFACTOR_REPORT.md
M	android/app/src/main/ic_launcher-playstore.png
D	android/app/src/main/res/drawable-xxxhdpi/ic_launcher_halo.webp
D	android/app/src/main/res/drawable/ic_launcher_art.xml
M	android/app/src/main/res/drawable/ic_launcher_foreground.xml
M	android/app/src/main/res/drawable/ic_launcher_foreground_tv.xml
M	android/app/src/main/res/drawable/ic_launcher_glyph.xml
M	android/app/src/main/res/drawable/ic_launcher_monochrome.xml
M	android/app/src/main/res/drawable/ic_launcher_plate.xml
M	android/app/src/main/res/drawable/ic_splash.xml
D	android/app/src/main/res/drawable/ic_splash_glyph.xml
M	android/app/src/main/res/mipmap-hdpi/ic_launcher.webp
M	android/app/src/main/res/mipmap-hdpi/ic_launcher_round.webp
M	android/app/src/main/res/mipmap-mdpi/ic_launcher.webp
M	android/app/src/main/res/mipmap-mdpi/ic_launcher_round.webp
M	android/app/src/main/res/mipmap-television-hdpi/ic_launcher.webp
M	android/app/src/main/res/mipmap-television-mdpi/ic_launcher.webp
M	android/app/src/main/res/mipmap-television-xhdpi/ic_launcher.webp
M	android/app/src/main/res/mipmap-television-xxhdpi/ic_launcher.webp
M	android/app/src/main/res/mipmap-television-xxxhdpi/ic_launcher.webp
M	android/app/src/main/res/mipmap-xhdpi/ic_banner.png
M	android/app/src/main/res/mipmap-xhdpi/ic_launcher.webp
M	android/app/src/main/res/mipmap-xhdpi/ic_launcher_round.webp
M	android/app/src/main/res/mipmap-xxhdpi/ic_launcher.webp
M	android/app/src/main/res/mipmap-xxhdpi/ic_launcher_round.webp
M	android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.webp
M	android/app/src/main/res/mipmap-xxxhdpi/ic_launcher_round.webp
M	android/app/src/main/res/values-night-v27/styles.xml
M	android/app/src/main/res/values/ic_launcher_background.xml
M	assets/images/icon.ico
M	assets/images/icon.png
A	assets/neon/about.svg
A	assets/neon/add.svg
A	assets/neon/chevron-down.svg
A	assets/neon/close.svg
A	assets/neon/connections.svg
A	assets/neon/copy.svg
A	assets/neon/core.svg
A	assets/neon/dashboard.svg
A	assets/neon/data-usage.svg
A	assets/neon/delete.svg
A	assets/neon/edit.svg
A	assets/neon/export.svg
A	assets/neon/import.svg
A	assets/neon/logs.svg
A	assets/neon/pin.svg
A	assets/neon/power.svg
A	assets/neon/profiles.svg
A	assets/neon/proxies.svg
A	assets/neon/refresh.svg
A	assets/neon/rules.svg
A	assets/neon/search.svg
A	assets/neon/settings.svg
A	assets/neon/signal.svg
A	assets/neon/speed-test.svg
A	assets/neon/theme.svg
A	assets/neon/traffic-down.svg
A	assets/neon/traffic-up.svg
A	assets/neon/warning.svg
A	assets_source/images/icon/iris.svg
M	lib/application.dart
M	lib/enum/enum.dart
M	lib/features/connection/connection_conditions.dart
M	lib/features/connection/mitm_texts.dart
M	lib/features/connection/tracker_app_well.dart
M	lib/features/connection/tracker_detail_parts.dart
M	lib/features/form/form_row.dart
M	lib/features/form/rule.dart
M	lib/features/ip_quality/ip_score.dart
M	lib/features/ip_quality/labels.dart
M	lib/pages/editor_find_panel.dart
M	lib/pages/error.dart
M	lib/ui/delay_color.dart
M	lib/ui/icons/app_glyphs.dart
M	lib/ui/icons/icons.dart
A	lib/ui/icons/neon.dart
M	lib/ui/iris_theme.dart
M	lib/ui/list_item.dart
M	lib/ui/scaffold/scaffold.dart
M	lib/ui/scaffold/scaffold_actions.dart
M	lib/ui/scaffold/scaffold_search.dart
M	lib/ui/setting_text_card.dart
M	lib/views/about.dart
M	lib/views/backup_and_restore.dart
M	lib/views/config/icon_sets.dart
M	lib/views/config/mitm_certificate.dart
M	lib/views/config/mitm_hosts.dart
M	lib/views/config/mitm_module_lines.dart
M	lib/views/config/mitm_modules.dart
M	lib/views/config/providers.dart
M	lib/views/config/rules.dart
M	lib/views/config/scripts.dart
M	lib/views/config/tailscale.dart
M	lib/views/config/user_agents.dart
M	lib/views/connection/capture_overview.dart
M	lib/views/dashboard/edit.dart
M	lib/views/dashboard/iris_overview.dart
M	lib/views/dashboard/style.dart
M	lib/views/dashboard/widgets/config_warnings_status.dart
M	lib/views/dashboard/widgets/current_outbound_exit.dart
M	lib/views/dashboard/widgets/current_outbound_toggle.dart
M	lib/views/dashboard/widgets/live_status_builtin.dart
M	lib/views/dashboard/widgets/live_status_list_hero.dart
M	lib/views/dashboard/widgets/mitm_consent_status.dart
M	lib/views/dashboard/widgets/service_status_badge.dart
M	lib/views/dashboard/widgets/traffic.dart
M	lib/views/hotkey.dart
M	lib/views/logs.dart
M	lib/views/profiles/custom/providers.dart
M	lib/views/profiles/profiles.dart
M	lib/views/profiles/resources.dart
M	lib/views/proxies/card.dart
M	lib/views/proxies/group_tabs.dart
M	lib/views/proxies/list.dart
M	lib/views/proxies/proxies.dart
M	lib/views/proxies/tab.dart
M	lib/views/theme.dart
M	lib/views/theme_color.dart
M	lib/views/theme_preview.dart
M	lib/views/tools.dart
M	lib/views/usage/usage_summary.dart
M	lib/widgets/record.dart
M	macos/Runner/AppIcon.icon/Assets/art.png
M	macos/Runner/AppIcon.icon/Assets/art_dark.png
M	macos/Runner/AppIcon.icon/Assets/plate.png
M	macos/Runner/AppIcon.icon/Assets/plate_dark.png
M	pubspec.yaml
M	windows/runner/resources/app_icon.ico
```
