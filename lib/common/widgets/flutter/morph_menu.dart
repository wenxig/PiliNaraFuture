import 'dart:math' as math;
import 'dart:ui' show SemanticsRole;

import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/common/app_motion.dart';
import 'package:pilinarafuture/common/widgets/list_morph.dart';

// A popped route cannot be pushed again. Hand off its live spring to a new
// route on the same button, without keeping the button alive.
final _menus = Expando<_MorphMenuRoute<Object?>>();

Future<T?> showMorphMenu<T>({
  required BuildContext context,
  required List<PopupMenuEntry<T>> items,
  RelativeRect? position,
  Rect? source,
  T? initialValue,
  double? elevation,
  Color? shadowColor,
  Color? surfaceTintColor,
  ShapeBorder? shape,
  EdgeInsetsGeometry? menuPadding,
  Color? color,
  bool useRootNavigator = false,
  BoxConstraints? constraints,
  Clip clipBehavior = Clip.antiAlias,
  RouteSettings? routeSettings,
  AnimationStyle? popUpAnimationStyle,
  bool? requestFocus,
}) {
  if (items.isEmpty) return Future.value();
  final navigator = Navigator.of(context, rootNavigator: useRootNavigator);
  final overlay = navigator.overlay!.context.findRenderObject()! as RenderBox;
  final anchor = context.findRenderObject();
  if (anchor is! RenderBox || !anchor.attached || !anchor.hasSize) {
    return Future.value();
  }
  // Explicit positions come from global pointer coordinates. Convert them
  // to the chosen navigator, including when it occupies only one pane.
  if (position != null) {
    final point = overlay.globalToLocal(Offset(position.left, position.top));
    position = RelativeRect.fromLTRB(point.dx, point.dy, point.dx, 0);
  }
  final rect =
      (source == null
          ? null
          : Rect.fromPoints(
              overlay.globalToLocal(source.topLeft),
              overlay.globalToLocal(source.bottomRight),
            )) ??
      (position == null
          ? Rect.fromPoints(
              anchor.localToGlobal(Offset.zero, ancestor: overlay),
              anchor.localToGlobal(
                anchor.size.bottomRight(Offset.zero),
                ancestor: overlay,
              ),
            )
          : Rect.fromCenter(
              center: Offset(position.left, position.top),
              width: 18,
              height: 18,
            ));
  final theme = PopupMenuTheme.of(context);
  final colors = ColorScheme.of(context);
  final labels = MaterialLocalizations.of(context);
  final selected = initialValue == null
      ? -1
      : items.indexWhere((item) => item.represents(initialValue));
  final key = GlobalKey();
  final menu = ConstrainedBox(
    constraints:
        constraints ?? const BoxConstraints(minWidth: 112, maxWidth: 280),
    child: IntrinsicWidth(
      stepWidth: 56,
      child: Semantics(
        role: SemanticsRole.menu,
        scopesRoute: true,
        namesRoute: true,
        label: labels.popupMenuLabel,
        explicitChildNodes: true,
        child: SingleChildScrollView(
          padding:
              menuPadding ??
              theme.menuPadding ??
              const EdgeInsets.symmetric(vertical: 4),
          child: ListBody(
            children: [
              for (int i = 0; i < items.length; i++)
                if (i == selected)
                  ColoredBox(
                    key: key,
                    color: Theme.of(context).highlightColor,
                    child: items[i],
                  )
                else
                  items[i],
            ],
          ),
        ),
      ),
    ),
  );
  if (selected >= 0) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (key.currentContext case final item?) Scrollable.ensureVisible(item);
    });
  }
  final previous = _menus[anchor];
  final resume = previous?.source == rect ? previous?.takeMotion() : null;
  final route = _MorphMenuRoute<T>(
    source: rect,
    position:
        position ?? RelativeRect.fromRect(rect, Offset.zero & overlay.size),
    resume: resume,
    settings: routeSettings,
    requestFocus: requestFocus,
    barrierLabel: labels.menuDismissLabel,
    style: MediaQuery.disableAnimationsOf(context)
        ? AnimationStyle.noAnimation
        : popUpAnimationStyle,
    themes: InheritedTheme.capture(from: context, to: navigator.context),
    surface: (layout, t, child) => PhysicalShape(
      clipper: _MenuOutline(
        layout,
        shape ??
            theme.shape ??
            const RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(16)),
            ),
        t,
      ),
      clipBehavior: t < 1 ? Clip.antiAlias : clipBehavior,
      elevation: t * (elevation ?? theme.elevation ?? 3),
      shadowColor: shadowColor ?? theme.shadowColor ?? colors.shadow,
      color: ElevationOverlay.applySurfaceTint(
        color ?? theme.color ?? colors.surfaceContainerLow,
        surfaceTintColor ?? theme.surfaceTintColor,
        elevation ?? theme.elevation ?? 3,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Transform.scale(
          scale: .86 + .14 * t,
          alignment: layout.origin,
          child: Opacity(opacity: Curves.easeOut.transform(t), child: child),
        ),
      ),
    ),
    menu: menu,
  );
  _menus[anchor] = route;
  route.completed.whenComplete(() {
    if (identical(_menus[anchor], route)) _menus[anchor] = null;
  });
  return navigator.push(route);
}

typedef _Motion = ({double value, double velocity});

class _MorphMenuRoute<T> extends PopupRoute<T> {
  _MorphMenuRoute({
    required this.source,
    required this.position,
    required this.resume,
    required this.barrierLabel,
    required this.style,
    required this.themes,
    required this.surface,
    required this.menu,
    super.settings,
    super.requestFocus,
  }) : super(traversalEdgeBehavior: TraversalEdgeBehavior.closedLoop);

  final Rect source;
  final RelativeRect position;
  final _Motion? resume;
  @override
  final String barrierLabel;
  final AnimationStyle? style;
  final CapturedThemes themes;
  final Widget Function(_MenuLayout, double, Widget) surface;
  final Widget menu;

  @override
  bool get isMenu => true;
  @override
  bool get barrierDismissible => true;
  @override
  Color? get barrierColor => null;
  @override
  Duration get transitionDuration => style?.duration ?? AppMotion.layout;
  @override
  Duration get reverseTransitionDuration =>
      style?.reverseDuration ?? transitionDuration;

  _Motion? takeMotion() {
    final current = controller;
    if (current == null || current.status != AnimationStatus.reverse) {
      return null;
    }
    final motion = (value: current.value, velocity: current.velocity);
    current.value = 0;
    return motion;
  }

  @override
  Simulation? createSimulation({required bool forward}) {
    if (style != null) return null;
    final start = forward ? resume : null;
    return disclosureSpring(
      start?.value ?? controller!.value,
      start?.velocity ?? controller!.velocity,
      forward,
    );
  }

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    final media = MediaQuery.of(context);
    return themes.wrap(
      MediaQuery.removePadding(
        context: context,
        removeTop: true,
        removeLeft: true,
        removeBottom: true,
        removeRight: true,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final bounds = Offset.zero & constraints.biggest;
            final screens = DisplayFeatureSubScreen.subScreensInBounds(
              bounds,
              DisplayFeatureSubScreen.avoidBounds(media),
            );
            final screen = screens.reduce(
              (a, b) =>
                  (a.center - source.center).distanceSquared <=
                      (b.center - source.center).distanceSquared
                  ? a
                  : b,
            );
            final safe = media.padding
                .deflateRect(bounds)
                .intersect(screen)
                .deflate(8);
            final layout = _MenuLayout(
              source,
              position,
              safe,
              Directionality.of(context),
            );
            return CustomSingleChildLayout(
              delegate: layout,
              child: AnimatedBuilder(
                animation: animation,
                child: menu,
                builder: (context, child) {
                  final t = media.disableAnimations
                      ? 1.0
                      : (style?.curve?.transform(animation.value) ??
                            animation.value);
                  return Opacity(
                    opacity: Curves.easeOut.transform((t * 3).clamp(0, 1)),
                    child: surface(layout, t, child!),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}

class _MenuLayout extends SingleChildLayoutDelegate {
  const _MenuLayout(this.source, this.position, this.safe, this.direction);
  final Rect source;
  final RelativeRect position;
  final Rect safe;
  final TextDirection direction;

  bool get right =>
      position.left > position.right ||
      (position.left == position.right && direction == TextDirection.rtl);

  Alignment get origin =>
      Alignment(right ? 1 : -1, source.center.dy > safe.center.dy ? 1 : -1);

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints.loose(
        Size(math.max(0, safe.width), math.max(0, safe.height)),
      );

  Offset offset(Size childSize) => Offset(
    (right ? source.right - childSize.width : position.left).clamp(
      safe.left,
      math.max(safe.left, safe.right - childSize.width),
    ),
    position.top.clamp(
      safe.top,
      math.max(safe.top, safe.bottom - childSize.height),
    ),
  );

  @override
  Offset getPositionForChild(Size size, Size childSize) => offset(childSize);

  @override
  bool shouldRelayout(_MenuLayout old) =>
      safe != old.safe ||
      source != old.source ||
      position != old.position ||
      direction != old.direction;
}

/// Clip the surface and its shadow along one path. Text is laid out once at
/// full width, so even long labels never reflow as the button grows.
class _MenuOutline extends CustomClipper<Path> {
  const _MenuOutline(this.layout, this.shape, this.t);
  final _MenuLayout layout;
  final ShapeBorder shape;
  final double t;

  @override
  Path getClip(Size size) {
    final end = Offset.zero & size;
    final start = layout.source.shift(-layout.offset(size));
    final rect = Rect.lerp(start, end, t)!;
    final outline = ShapeBorder.lerp(
      RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(start.shortestSide / 2),
      ),
      shape,
      t,
    )!;
    return outline.getOuterPath(rect, textDirection: layout.direction);
  }

  @override
  bool shouldReclip(_MenuOutline old) =>
      t != old.t || shape != old.shape || layout != old.layout;
}
