import 'package:flutter/widgets.dart';

abstract final class IrisMotion {
  static const enter = Cubic(0.22, 1, 0.36, 1);
  static const exit = Cubic(0.4, 0, 0.8, 0.4);
  static const expand = Duration(milliseconds: 240);
  static const fast = Duration(milliseconds: 160);
  static const scan = Duration(milliseconds: 640);
  static const page = Duration(milliseconds: 210);
}
