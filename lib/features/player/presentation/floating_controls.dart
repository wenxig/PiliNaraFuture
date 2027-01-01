import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/player/domain/layout.dart';
import 'package:pilinarafuture/features/player/presentation/control_plane.dart';
import 'package:pilinarafuture/features/player/presentation/control_transition.dart';

/// Place the original controls, with their own gestures, tooltips and menus.
/// Empty capability-dependent builders paint nothing and do not intercept
/// taps meant for the video underneath.
class FloatingControls extends StatelessWidget {
  const FloatingControls({
    super.key,
    required this.layout,
    required this.locked,
    required this.controls,
    required this.sides,
    required this.buttons,
  });
  final FullscreenLayout layout;
  final bool locked;
  final AnimationController controls;
  final AnimationController sides;
  final Map<PlayerLayoutControl, Widget?> buttons;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, constraints) {
      final size = constraints.biggest;
      if (size.isEmpty || !size.isFinite) return const SizedBox.shrink();
      final plane = ControlPlane(size, layout);
      return Stack(
        fit: StackFit.expand,
        children: [
          for (final MapEntry(key: item, value: rect) in plane.frames.entries)
            if (layout.shows(item) || (locked && item == .lock))
              if (buttons[item] case final child?)
                Positioned.fromRect(
                  key: ValueKey(item),
                  rect: rect,
                  child: PlayerControlTransition(
                    controller: item.isSide ? sides : controls,
                    offset: Offset.zero,
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: DecoratedBox(
                          decoration: const BoxDecoration(
                            color: Color(0x70000000),
                            borderRadius: BorderRadius.all(Radius.circular(10)),
                          ),
                          child: child,
                        ),
                      ),
                    ),
                  ),
                ),
        ],
      );
    },
  );
}
