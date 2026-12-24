import 'package:fl_clash/features/features.dart';
import 'package:fl_clash/widgets/widgets.dart';

List<int> connectionIds(ConnectionRows rows) => [
  for (var index = 0; index < rows.length; index++)
    if (rows.rowAt(index) case MinuteRecord(:final item)) item,
];
