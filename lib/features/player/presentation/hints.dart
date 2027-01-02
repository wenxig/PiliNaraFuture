import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/design/motion/reveal.dart';
import 'package:pilinarafuture/features/player/domain/speed_lock_hint.dart';
import 'package:pilinarafuture/features/player/presentation/speed_lock_arrows.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/state/signals.dart';

/// Reading a null snapshot unsubscribes from the changing values. Keep only
/// the last visible presentation for the exit, including a reversed exit.
class PlayerHint extends StatefulWidget {
  const PlayerHint({
    super.key,
    required this.read,
    this.beginScale = .94,
  });

  final Widget? Function() read;
  final double beginScale;

  @override
  State<PlayerHint> createState() => _PlayerHintState();
}

class _PlayerHintState extends State<PlayerHint> {
  Widget _last = const SizedBox.shrink();

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: SignalBuilder(
      builder: (_) {
        final next = widget.read();
        if (next != null) _last = next;
        return Reveal(
          visible: next != null,
          beginScale: widget.beginScale,
          child: TickerMode(enabled: next != null, child: _last),
        );
      },
    ),
  );
}

class LevelHint extends StatelessWidget {
  const LevelHint({
    super.key,
    required this.visible,
    required this.level,
    this.brightness = false,
  });

  final ReadonlySignal<bool> visible;
  final ReadonlySignal<double> level;
  final bool brightness;

  @override
  Widget build(BuildContext context) => Center(
    child: PlayerHint(
      read: () {
        if (!visible.value) return null;
        final value = level.value;
        final icon = brightness
            ? switch (value) {
                < 1 / 3 => Icons.brightness_low,
                < 2 / 3 => Icons.brightness_medium,
                _ => Icons.brightness_high,
              }
            : switch (value) {
                <= 0 => Icons.volume_off,
                < .5 => Icons.volume_down,
                _ => Icons.volume_up,
              };
        return HintPill(
          icon: Icon(icon, size: brightness ? 18 : 20, color: Colors.white),
          text: '${(value * 100).round()}%',
        );
      },
    ),
  );
}

class SpeedHint extends StatelessWidget {
  const SpeedHint({
    super.key,
    required this.hint,
    required this.speed,
    required this.fullscreen,
  });

  final ReadonlySignal<SpeedLockHint> hint;
  final double Function() speed;
  final bool fullscreen;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: FractionalTranslation(
      translation: Offset(0, fullscreen ? 1.2 : .8),
      child: PlayerHint(
        read: () {
          final phase = hint.value;
          if (phase.isNone) return null;
          final icon = switch (phase) {
            SpeedLockHint.swipeUpToLock => const SpeedLockArrows(),
            SpeedLockHint.swipeDownToUnlock => const SpeedLockArrows(
              down: true,
            ),
            SpeedLockHint.releaseToLock => const Icon(
              Icons.lock_rounded,
              color: Colors.white,
              size: 16,
            ),
            SpeedLockHint.releaseToUnlock => const Icon(
              Icons.lock_open_rounded,
              color: Colors.white,
              size: 16,
            ),
            _ => null,
          };
          return HintPill(
            icon: icon,
            text: tr('player.hint.${phase.name}', [speed()]),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            spacing: 6,
            minHeight: 22,
          );
        },
      ),
    ),
  );
}

class HintPill extends StatelessWidget {
  const HintPill({
    super.key,
    required this.text,
    this.icon,
    this.padding = const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
    this.spacing = 2,
    this.minHeight = 0,
    this.fontSize = 13,
  });

  final String text;
  final Widget? icon;
  final EdgeInsets padding;
  final double spacing;
  final double minHeight;
  final double fontSize;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const ShapeDecoration(
      color: Color(0x88000000),
      shape: StadiumBorder(),
    ),
    child: Padding(
      padding: padding,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: minHeight),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: spacing,
          children: [
            ?icon,
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  text,
                  maxLines: 1,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: fontSize,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
