import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/theme/context.dart';
import 'package:pilinarafuture/models/common/badge_type.dart';
import 'package:pilinarafuture/utils/extension/string_ext.dart';

class PBadge extends StatelessWidget {
  final String? text;

  final bool isStack;
  final int? maxLines;
  final double? top;
  final double? right;
  final double? bottom;
  final double? left;
  final EdgeInsets? padding;

  final PBadgeType type;
  final PBadgeSize size;

  final double fontSize;
  final bool isBold;
  final double? textScaleFactor;

  const PBadge({
    super.key,
    required this.text,
    this.top,
    this.right,
    this.bottom,
    this.left,
    this.type = PBadgeType.primary,
    this.size = PBadgeSize.medium,
    this.isStack = true,
    this.maxLines,
    this.fontSize = 11,
    this.isBold = true,
    this.textScaleFactor,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    if (text.isNullOrEmpty) {
      return const SizedBox.shrink();
    }

    final colorScheme = ColorScheme.of(context);

    final Color bgColor;
    final Color color;
    Color? borderColor;

    switch (type) {
      case PBadgeType.primary:
        bgColor = colorScheme.primary;
        color = colorScheme.onPrimary;
      case PBadgeType.secondary:
        bgColor = colorScheme.secondaryContainer.withValues(alpha: 0.5);
        color = colorScheme.onSecondaryContainer;
      case PBadgeType.gray:
        bgColor = Colors.black45;
        color = Colors.white;
      case PBadgeType.error:
        if (colorScheme.isDark) {
          bgColor = colorScheme.errorContainer;
          color = colorScheme.onErrorContainer;
        } else {
          bgColor = colorScheme.error;
          color = colorScheme.onError;
        }
      case PBadgeType.line_primary:
        color = colorScheme.primary;
        bgColor = Colors.transparent;
        borderColor = colorScheme.primary;
      case PBadgeType.line_secondary:
        color = colorScheme.secondary;
        bgColor = Colors.transparent;
        borderColor = colorScheme.secondary;
      case PBadgeType.free:
        bgColor = colorScheme.freeColor;
        color = Colors.white;
      case PBadgeType.shop:
        bgColor = colorScheme.secondaryContainer.withValues(alpha: 0.5);
        color = colorScheme.onSurfaceVariant;
    }

    final BorderRadius br = size == .small
        ? const .all(.circular(3))
        : const .all(.circular(4));

    // Keep the 1 dp inset for both styles without painting a transparent border.
    final content = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: br,
        color: bgColor,
        border: borderColor == null ? null : Border.all(color: borderColor),
      ),
      child: Padding(
        padding: padding == null
            ? const EdgeInsets.symmetric(vertical: 3, horizontal: 4)
            : padding! + const EdgeInsets.all(1),
        child: Text(
          text!,
          maxLines: maxLines,
          overflow: maxLines == null ? null : TextOverflow.ellipsis,
          textScaler: textScaleFactor != null
              ? .linear(textScaleFactor!)
              : null,
          style: TextStyle(
            height: 1,
            fontSize: fontSize,
            color: color,
            fontWeight: isBold ? FontWeight.bold : null,
          ),
          strutStyle: StrutStyle(
            leading: 0,
            height: 1,
            fontSize: fontSize,
            fontWeight: isBold ? FontWeight.bold : null,
          ),
        ),
      ),
    );
    if (isStack) {
      return Positioned(
        top: top,
        left: left,
        right: right,
        bottom: bottom,
        child: content,
      );
    } else {
      return content;
    }
  }
}
