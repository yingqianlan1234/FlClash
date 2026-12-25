import 'dart:io';

import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/views/config/dns.dart';
import 'package:fl_clash/views/config/ntp.dart';
import 'package:fl_clash/views/config/sniffer.dart';
import 'package:fl_clash/views/config/tun.dart';
import 'package:fl_clash/views/profiles/custom/group_options.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final rows = File('SETTINGS_INVENTORY.md')
      .readAsLinesSync()
      .where((line) => RegExp(r'^\| \d+ \|').hasMatch(line))
      .map((line) => line.split('|').map((cell) => cell.trim()).toList())
      .toList();

  test('every inventoried entry has a domain, activation path and phase', () {
    expect(rows, hasLength(710));
    for (final (index, row) in rows.indexed) {
      expect(int.parse(row[1]), index + 1);
      expect(row[2], isIn(['01', '02', '03', '04', '05']));
      expect(row[3], isNotEmpty);
      expect(row[4], isNotEmpty);
      expect(row[5], isIn(['A', 'U', 'R', 'F', 'A*', 'A/R', 'U/R', '移除']));
      expect(row[6], row[2] == '05' ? '三' : '四');
    }
  });

  test(
    'legacy editors expose the inventoried fields on supported platforms',
    () {
      expect(
        const DnsView().spec.values,
        unorderedEquals(DnsOverrideKey.normalProfileKeys),
      );
      expect(
        DnsView.profile(1).spec.values,
        unorderedEquals(DnsOverrideKey.values),
      );
      expect(NtpView(1).spec.values, unorderedEquals(NtpOverrideKey.values));
      expect(
        SnifferView(1).spec.values,
        unorderedEquals(SnifferOverrideKey.values),
      );
      expect(
        TunView(1, isLinux: true, isWindows: false).spec.values,
        unorderedEquals(TunOverrideKey.values),
      );
      expect(
        appTunOverrideSpec(isLinux: true, isWindows: false).values,
        unorderedEquals(TunOverrideKey.values),
      );
    },
  );

  test('the retired palette has no editor or selector left', () {
    for (final path in [
      'lib/views/theme_color.dart',
      'lib/widgets/palette.dart',
    ]) {
      expect(File(path).existsSync(), isFalse);
    }
    for (final path in [
      'lib/views/theme.dart',
      'lib/views/theme_summary.dart',
      'lib/views/theme_text_scale.dart',
      'lib/widgets/widgets.dart',
      'lib/models/state.dart',
      'lib/models/config.dart',
      'lib/providers/state/theme.dart',
    ]) {
      expect(
        File(path).readAsStringSync(),
        isNot(
          matches(
            RegExp(
              r'\b(theme_color|palette|ThemePrimaryColorItem|ThemeColorsSelectorState|primaryColors?|colorStyle|schemeVariant)\b',
            ),
          ),
        ),
        reason: path,
      );
    }
  });

  test('all override paths, protocol options and shortcuts have entries', () {
    void covers(String path, Iterable<String> fields) {
      final listed = rows.where((row) => row[3] == path).map((row) => row[4]);
      expect(
        listed,
        containsAll(fields.map((field) => '`$field`')),
        reason: path,
      );
    }

    final dns = DnsOverrideKey.values.map((key) => key.path);
    covers(
      '网络接管 → DNS',
      DnsOverrideKey.normalProfileKeys.map((key) => key.path),
    );
    covers('订阅 → 自定义 → Dns', dns);
    final tun = TunOverrideKey.values.map((key) => key.path);
    covers('网络接管 → 网络 → 桌面TUN覆盖', tun);
    covers('订阅 → 自定义 → 更多 → Tun', tun);
    covers('订阅 → 自定义 → 更多 → Ntp', NtpOverrideKey.values.map((key) => key.path));
    covers(
      '订阅 → 自定义 → 更多 → Sniffer',
      SnifferOverrideKey.values.map((key) => key.path),
    );
    covers(
      '网络接管 → 通用 → 核心覆盖',
      GeneralOverrideKey.values.map((key) => key.path),
    );
    covers('订阅 → 自定义 → 组', ProxyGroupOption.values.map((item) => item.name));
    covers('配置资源 → 本地节点 → 按协议', ProxyField.values.map((key) => key.name));
    covers(
      '诊断 → HTTP捕获 → MITM模块 → 规则',
      MitmList.values.map((item) => item.key),
    );
    covers('应用 → 更多 → 热键', HotAction.values.map((key) => key.name));
  });
}
