# IrisClash 重构后 CI 修复第一轮

基线为 `iris-ui` 的 `3467e5d2`。以下按该提交实际存在的测试和断言列出 23 个场景。清单中的部分名称与源码不符，尤其是第 7 项，不能把本轮修改等同于 23 项 CI 复测通过。

## 逐项处理

| 序号 | 场景及定性 | 原断言或故障 → 本轮处理 |
| --- | --- | --- |
| 1 | TV 自适应图标，测试同步 | 百分比 inset、旧图高 70.12 dp → TV 独立前景入口引用共用矢量，inset 精确为 0dp，高 64.8 dp。保留底板、72 dp 安全区四边及中心误差 0.5 dp 检查。 |
| 2 | 手机自适应图标，测试同步 | 百分比 inset、高 45.69 dp、图案和光晕半径各 ≤33 dp → 0dp、高 64.8 dp，保留居中和半径 ≤33 dp，核对手机前景和底板引用。移除光晕后的完整图案由第 3 项逐路径校验。 |
| 3 | 图标图层，测试同步 | 旧 art 叠层必须有 WebP 光晕及描边矢量 → 底板色必须为 #161616，共享矢量的 7 条路径、顺序及填色须逐项等于 iris.svg 去掉外框后的内容。 |
| 4 | 启动页，测试同步 | 单独的无描边图、启动器有描边、高 45.69/108×288 dp → 日夜均用 ic_splash 和深底，0dp 直接引用同一无描边矢量，高 172.8 dp。保留中心及半径 ≤96 dp 检查。 |
| 5 | 预览文件长度，真回归 | MiniSplitScreen.build 和裁剪路径改用表达式函数，890 → 886 行。棘轮要求上限等于实际值，887 → 886。 |
| 6 | 扫码页主题，真回归 | 强制深色时还继承了 pureBlack，表面为 #000000。扫码页通过主题入口明确关闭纯黑覆盖，恢复 #0b0c0e，保留字体、全局主题设置和相机启动遮罩。原测试不变。 |
| 7 | 未提供旗帜的 T1，测试同步。清单中的选中态另待核实 | 实际用例检查七个国家的旗帜资源及 T1 回退。旧 proxies 图标恰好 1 个 → location 恰好 1 个，保留资源及异常断言。 |
| 8 | 切换为空国家码，测试同步 | proxies 1 个、徽章内 SVG 为 0 → location 1 个，徽章的唯一 SVG 必须就是定位图标的 SVG，不能残留旗帜。 |
| 9 | 无国家码时检查地址，测试同步 | proxies 1 个 → location 1 个，保留无骨架及检查环 1 个的断言。 |
| 10 | JP 切换到 T1，测试同步 | 先核对 JP 旗帜，随后 proxies 1 个 → location 1 个。 |
| 11 | 代理组弹层，测试同步 | 可点击操作区内 bolt → speed，测速已改用表盘。fill 仍为 1，保留搜索、布局、关闭及进度检查。 |
| 12 | 用量多词筛选，真回归 | 停靠 SearchField 默认 Glyphs.search → AppGlyphs.search，恢复与顶栏一致的 Neon 入口。保留点击、筛选及空结果断言。 |
| 13 | 应用和节点显示名搜索，真回归 | 同一停靠入口修复，保留两类名称搜索断言。 |
| 14 | 按节点译名搜索，真回归 | 同一入口修复，保留中文译名命中断言。 |
| 15 | 用量搜索读取失败，真回归 | 同一入口修复，保留错误、旧结果清除和恢复断言。 |
| 16 | 延迟状态色，真回归 | 120 ms 的 successFill → success，800 ms 的 warningFill → warning。前者浅色绿色通道从约 0.655 恢复到 110/255。负延迟仍取 error，空值与 600 ms 分界不变。原测试不变。 |
| 17 | 无玻璃按钮切换，测试同步 | Sync1 精确类型 GlyphIcon → NeonIcon，仍为 2 个，保留逐帧无滤镜断言。 |
| 18 | 标准玻璃按钮切换，测试同步 | 同上，仍为 2 个。 |
| 19 | 共享玻璃槽位，测试同步 | GlyphIcon → NeonIcon，推入 Sync 保持 2、2、1，退回 Add 保持 2、1。 |
| 20 | 推入时保留返回按钮，测试同步 | GlyphIcon → NeonIcon，第二个返回按钮及 Sync2 各 1 个。 |
| 21 | 缩放时保留返回按钮，测试同步 | GlyphIcon → NeonIcon，末个返回按钮仍为 1 个。 |
| 22 | 桌面代理页测速，测试同步 | AppBar 内 bolt → speed，保留 fill 为 1、实际请求节点及进度指示器断言。 |
| 23 | 停靠搜索取消按钮，测试同步 | Cancel 内精确类型 GlyphIcon → 指定 AppGlyphs.close，保留 onSurface、按钮尺寸、12 单位间距、清空及收起断言。 |

第 1–4 项依据 `REFACTOR_REPORT.md` 和 `assets_source/images/icon/iris.svg`。960 单位画布已含留白，外弧半径 288，换算到 108 dp 为 32.4 dp。重复内缩会缩小图案。TV 位图与横幅独立，未改资源。第 7–10 项依据未知地区改用定位标记的设计。第 17–21 项实际测试的是栏按钮过渡，NeonIcon 继承 GlyphIcon，精确类型查找不会匹配子类。

**未对应的布尔失败**  基线没有 `test/views/current_outbound_view_test.dart` 或 `flags the selected outbound as current`。实际 `test/views/dashboard/current_outbound_test.dart` 的两处 isTrue 检查 hideIp 和 isStartProvider。重构区间的 current_outbound 相关实现差异仅涉及图标，未发现选中判定变化。未更改这两个布尔断言或选中逻辑。清单所述实际 false、期望 true 若来自独立用例，仍可能失败，需对应提交及 CI 堆栈定位。

## 修改文件

- 实现共 5 个文件。 `lib/manager/theme_manager.dart`、`lib/pages/scan.dart`、`lib/ui/delay_color.dart`、`lib/ui/scaffold/scaffold_search.dart`、`lib/views/theme_preview.dart`。
- 测试及棘轮共 7 个文件。 `test/android_tv_launcher_icon_test.dart`、`test/lint/length_ratchets.txt`、`test/views/dashboard/current_outbound_test.dart`、`test/views/dashboard/proxy_groups_card_test.dart`、`test/widgets/bar_item_presence_test.dart`、`test/widgets/proxies_pull_test.dart`、`test/widgets/sheet_search_test.dart`。出口测试缩短 1 行，上限同步从 1561 降至 1560。
- 本报告 `FIX_REPORT.md`。原有 `test/pages/scan_test.dart`、`test/views/usage_all_test.dart`、`test/common/color_test.dart` 未改动。

## 验证边界

- 使用临时 Dart 3.14.5 格式化 11 个 Dart 文件，按 pubspec 的语言版本 3.10 解析。缺少 Flutter 依赖，临时 package_config 只声明本包和语言版本。仓库检查脚本通过生成文件、格式、注释密度三项。另核对三份受棘轮约束文件的实际行数为 886、1560、1172。
- 独立用 XML 解析器核对 7 条路径、颜色和 3 处 inset。ImageMagick 读取 TV 五档边长 80、120、160、240、320，横幅 320×180，查看了最大 TV 图标和横幅拼图。
- 用 Material Color Utilities 按 Prism 的 HCT 种子与色调计算 WCAG 对比度。浅色白卡上的成功、警告为 6.47、6.47，深色 #15171a 卡片上为 10.52、10.55。Iris 次要文字对画布浅色 6.60、深色 7.71。未覆盖相机实时画面和玻璃叠层。
- 本机没有 Flutter，未执行 flutter pub get、flutter analyze --no-fatal-infos、flutter test 或真机渲染。格式解析不验证类型、交互、选中态或实际动画帧。未推送。
