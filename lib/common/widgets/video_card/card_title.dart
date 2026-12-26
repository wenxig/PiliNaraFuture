import 'package:material_ui/material_ui.dart';

/// 固定高度横卡的标题只显示能完整放下的行，避免放大字体后露出半行。
class ExpandedCardTitle extends StatelessWidget {
  const ExpandedCardTitle({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Expanded(
    child: LayoutBuilder(
      builder: (context, constraints) {
        final style = DefaultTextStyle.of(context).style;
        final fontSize = style.fontSize ?? 14;
        final lineHeight = fontSize * (style.height ?? 1.5).clamp(1.5, 2.0);
        final height = constraints.maxHeight;
        final scaled = MediaQuery.textScalerOf(context).scale(lineHeight);
        return MediaQuery.withClampedTextScaling(
          maxScaleFactor: height / lineHeight,
          child: DefaultTextStyle.merge(
            maxLines: height >= scaled.ceil() * 2 ? 2 : 1,
            overflow: TextOverflow.ellipsis,
            child: child,
          ),
        );
      },
    ),
  );
}
