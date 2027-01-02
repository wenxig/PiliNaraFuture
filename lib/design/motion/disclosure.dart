import 'dart:math' show pi;

import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/spring.dart';

class DisclosureMotion extends StatelessWidget {
  const DisclosureMotion({
    super.key,
    required this.open,
    required this.builder,
    this.child,
  });

  final bool open;
  final Widget Function(BuildContext, double, Widget?) builder;
  final Widget? child;

  @override
  Widget build(BuildContext context) => SpringProgress(
    open: open,
    builder: (context, progress) => AnimatedBuilder(
      animation: progress,
      builder: (context, child) => builder(context, progress.value, child),
      child: child,
    ),
  );
}

class ListMorph extends StatelessWidget {
  const ListMorph({
    super.key,
    required this.open,
    required this.child,
    this.origin = Alignment.topCenter,
  });

  final bool open;
  final Widget child;
  final Alignment origin;

  @override
  Widget build(BuildContext context) => DisclosureMotion(
    open: open,
    child: child,
    builder: (context, t, child) => MorphBody(
      progress: t,
      open: open,
      origin: origin,
      child: child!,
    ),
  );
}

/// Keep content at its final layout width while its rounded aperture grows
/// from the control. Unmount only at rest, and release input on the first frame.
class MorphBody extends StatelessWidget {
  const MorphBody({
    super.key,
    required this.progress,
    required this.open,
    required this.child,
    this.origin = Alignment.topCenter,
  });

  final double progress;
  final bool open;
  final Widget child;
  final Alignment origin;

  @override
  Widget build(BuildContext context) {
    final t = progress;
    if (t == 0 && !open) return const SizedBox.shrink();
    return ExcludeFocus(
      excluding: !open,
      child: IgnorePointer(
        ignoring: !open,
        child: ExcludeSemantics(
          excluding: !open,
          child: ClipRRect(
            clipper: DisclosureClipper(t, origin),
            clipBehavior: t == 1 ? Clip.none : Clip.antiAlias,
            child: Align(
              alignment: origin,
              heightFactor: t,
              widthFactor: 1,
              child: Transform.scale(
                alignment: origin,
                scale: .88 + .12 * t,
                child: Opacity(
                  opacity: Curves.easeOut.transform(t),
                  child: child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class DisclosureClipper extends CustomClipper<RRect> {
  const DisclosureClipper(
    this.progress,
    this.origin, {
    this.axis = Axis.vertical,
  });

  final Axis axis;

  final double progress;
  final Alignment origin;

  @override
  RRect getClip(Size size) {
    final width = axis == Axis.vertical ? size.width : size.height;
    final start = width.clamp(0.0, 48.0);
    final reveal =
        start + (width - start) * Curves.easeOutCubic.transform(progress);
    return RRect.fromRectAndRadius(
      origin.inscribe(
        axis == Axis.vertical
            ? Size(reveal, size.height)
            : Size(size.width, reveal),
        Offset.zero & size,
      ),
      Radius.circular(20 * (1 - progress)),
    );
  }

  @override
  bool shouldReclip(DisclosureClipper old) =>
      progress != old.progress || origin != old.origin || axis != old.axis;
}

/// A disclosure row retains its PageStorage state just like ExpansionTile.
class MorphExpansionTile extends StatefulWidget {
  const MorphExpansionTile({
    super.key,
    required this.title,
    this.trailing,
    this.initiallyExpanded = false,
    this.dense,
    this.minTileHeight,
    this.iconColor,
    this.collapsedIconColor,
    this.childrenPadding = EdgeInsets.zero,
    this.children = const [],
  });

  final Widget title;
  final Widget? trailing;
  final bool initiallyExpanded;
  final bool? dense;
  final double? minTileHeight;
  final Color? iconColor;
  final Color? collapsedIconColor;
  final EdgeInsetsGeometry childrenPadding;
  final List<Widget> children;

  @override
  State<MorphExpansionTile> createState() => _MorphExpansionTileState();
}

class _MorphExpansionTileState extends State<MorphExpansionTile> {
  bool? _expanded;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _expanded ??=
        PageStorage.maybeOf(context)?.readState(context) as bool? ??
        widget.initiallyExpanded;
  }

  void _toggle() {
    setState(() => _expanded = !_expanded!);
    PageStorage.maybeOf(context)?.writeState(context, _expanded);
  }

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.of(context);
    final open = _expanded!;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return DisclosureMotion(
      open: open,
      child: Padding(
        padding: widget.childrenPadding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: widget.children,
        ),
      ),
      builder: (context, t, child) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            expanded: open,
            child: ListTile(
              title: widget.title,
              dense: widget.dense,
              minTileHeight: widget.minTileHeight,
              onTap: _toggle,
              textColor: Color.lerp(colors.onSurface, colors.primary, t),
              iconColor: Color.lerp(
                widget.collapsedIconColor ?? colors.onSurfaceVariant,
                widget.iconColor ?? colors.primary,
                t,
              ),
              trailing:
                  widget.trailing ??
                  Transform.rotate(
                    angle: t * pi,
                    child: const Icon(Icons.expand_more),
                  ),
            ),
          ),
          MorphBody(
            progress: t,
            open: open,
            origin: rtl ? Alignment.topLeft : Alignment.topRight,
            child: child!,
          ),
        ],
      ),
    );
  }
}
