import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';

class IrisConfigCanvas extends StatelessWidget {
  const IrisConfigCanvas({
    super.key,
    required this.children,
    this.controller,
    this.inset = true,
  });

  final List<Widget> children;
  final ScrollController? controller;
  final bool inset;

  @override
  Widget build(BuildContext context) {
    final padding = inset ? context.listInsets.page() : EdgeInsets.zero;
    return IrisDotCanvas(
      child: PrismListView(
        controller: controller,
        padding: padding.copyWith(
          top: context.contentTopPadding,
          bottom: 32 + context.bottomInset,
        ),
        itemCount: children.length,
        itemBuilder: (_, index) => children[index],
      ),
    );
  }
}
