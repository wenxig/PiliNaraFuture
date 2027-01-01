import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/custom_arc.dart';
import 'package:pilinarafuture/design/motion/count.dart';
import 'package:pilinarafuture/design/theme/context.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/utils/num_utils.dart';

class ActionItem extends StatelessWidget {
  const ActionItem({
    super.key,
    required this.icon,
    this.selectIcon,
    this.onTap,
    this.onLongPress,
    String? text,
    this.count,
    this.selectStatus = false,
    required this.semanticsLabel,
    this.expand = true,
    this.overlay = false,
    this.iconSize,
    this.animation,
    this.onStartTriple,
    this.onCancelTriple,
  }) : assert(!selectStatus || selectIcon != null),
       assert(text == null || count == null),
       _text = text,
       _isThumbsUp = onStartTriple != null;

  final Icon icon;
  final Icon? selectIcon;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final num? count;
  final String? _text;
  String? get text => count == null ? _text : NumUtils.numFormat(count);
  final bool selectStatus;
  final String semanticsLabel;
  final bool expand;
  final bool overlay;
  final double? iconSize;
  final Animation<double>? animation;
  final VoidCallback? onStartTriple;
  final void Function([bool])? onCancelTriple;
  final bool _isThumbsUp;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final expand = this.expand && !overlay;
    final colorScheme = theme.colorScheme;
    late final primary = !expand && colorScheme.isLight
        ? colorScheme.inversePrimary
        : colorScheme.primary;
    Widget child = Icon(
      selectStatus ? selectIcon!.icon! : icon.icon,
      size: iconSize ?? (overlay ? 32 : 18),
      color: selectStatus
          ? selectIcon!.color ?? primary
          : icon.color ?? (overlay ? Colors.white : colorScheme.outline),
      semanticLabel: semanticsLabel,
    );

    if (animation != null) {
      child = Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          AnimatedBuilder(
            animation: animation!,
            builder: (context, child) =>
                Arc(size: 28, color: primary, progress: -animation!.value),
          ),
          child,
        ],
      );
    }
    if (overlay || animation == null) {
      child = SizedBox.square(dimension: overlay ? 32 : 28, child: child);
    }

    child = Material(
      type: .transparency,
      child: InkWell(
        borderRadius: const .all(.circular(6)),
        onTap: _isThumbsUp ? null : onTap,
        onLongPress: _isThumbsUp ? null : onLongPress,
        onSecondaryTap: PlatformUtils.isMobile || _isThumbsUp
            ? null
            : onLongPress,
        onTapDown: _isThumbsUp ? (_) => onStartTriple!() : null,
        onTapUp: _isThumbsUp ? (_) => onCancelTriple!(true) : null,
        onTapCancel: _isThumbsUp ? onCancelTriple : null,
        child: (overlay || expand)
            ? Column(
                mainAxisSize: MainAxisSize.min,
                spacing: overlay ? 3 : 0,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [child, _buildText(theme)],
              )
            : child,
      ),
    );
    return expand ? Expanded(child: child) : child;
  }

  Widget _buildText(ThemeData theme) {
    final style = overlay
        ? const TextStyle(color: Colors.white, fontSize: 11)
        : TextStyle(
            color: selectStatus
                ? theme.colorScheme.primary
                : theme.colorScheme.outline,
            fontSize: theme.textTheme.labelSmall!.fontSize,
          );
    if (count case final value?) {
      return CountTransition(value: value, label: text!, style: style);
    }
    return Text(text ?? '-', style: style);
  }
}
