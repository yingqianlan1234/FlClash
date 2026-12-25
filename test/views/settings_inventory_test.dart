import 'dart:io';

import 'package:fl_clash/enum/enum.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final rows = File('SETTINGS_INVENTORY.md')
      .readAsLinesSync()
      .where((line) => RegExp(r'^\| \d+ \|').hasMatch(line))
      .map((line) => line.split('|').map((cell) => cell.trim()).toList())
      .toList();

  test('every inventoried entry has a domain, activation path and phase', () {
    expect(rows, hasLength(629));
    for (final (index, row) in rows.indexed) {
      expect(int.parse(row[1]), index + 1);
      expect(row[2], isIn(['01', '02', '03', '04', '05']));
      expect(row[3], isNotEmpty);
      expect(row[4], isNotEmpty);
      expect(row[5], isIn(['A', 'U', 'R', 'F', 'A*', 'A/R', 'U/R', '移除']));
      expect(row[6], row[2] == '05' ? '三' : '四');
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
    covers('网络接管 → DNS', dns);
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
    covers('配置资源 → 本地节点 → 按协议', ProxyField.values.map((key) => key.name));
    covers('应用 → 更多 → 热键', HotAction.values.map((key) => key.name));
  });
}
