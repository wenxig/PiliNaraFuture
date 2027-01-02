import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/reveal.dart';
import 'package:pilinarafuture/design/motion/tokens.dart';
import 'package:pilinarafuture/features/shorts/application/playback.dart';
import 'package:pilinarafuture/i18n/strings.dart';

/// Only the overlay observes gesture timers. A disappearing icon must never
/// rebuild the video texture, background blur, action rail or comments.
final class ClipHints extends ChangeNotifier {
  Timer? _iconTimer, _heartTimer;
  bool _show = false;
  bool _playing = true;
  bool _fast = false;
  bool get fast => _fast;
  ({Offset offset, Object id})? _heart;

  bool toggle() {
    _playing = !_playing;
    _show = true;
    _iconTimer?.cancel();
    _iconTimer = Timer(const Duration(milliseconds: 650), () {
      _show = false;
      notifyListeners();
    });
    notifyListeners();
    return _playing;
  }

  void like(Offset offset) {
    _heart = (offset: offset, id: Object());
    _heartTimer?.cancel();
    _heartTimer = Timer(const Duration(milliseconds: 780), () {
      _heart = null;
      notifyListeners();
    });
    notifyListeners();
  }

  void speed(bool value) {
    if (value == _fast) return;
    _fast = value;
    notifyListeners();
  }

  void reset() {
    _iconTimer?.cancel();
    _heartTimer?.cancel();
    _playing = true;
    if (!_show && !_fast && _heart == null) return;
    _show = false;
    _heart = null;
    _fast = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _iconTimer?.cancel();
    _heartTimer?.cancel();
    super.dispose();
  }
}

class ClipFeedback extends StatelessWidget {
  const ClipFeedback({super.key, required this.hints});
  final ClipHints hints;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ExcludeSemantics(
      child: ListenableBuilder(
        listenable: hints,
        builder: (context, _) => Stack(
          alignment: Alignment.center,
          children: [
            Reveal(
              visible: hints._show,
              child: Icon(
                hints._playing ? Icons.play_arrow_rounded : Icons.pause_rounded,
                size: 72,
                color: Colors.white70,
              ),
            ),
            Positioned(
              top: 76,
              left: 0,
              right: 0,
              child: Center(
                child: Reveal(
                  visible: hints.fast,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      tr('pages.shorts.item.text_1ed4ce50'),
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),
                ),
              ),
            ),
            if (hints._heart case final heart?)
              Positioned(
                left: heart.offset.dx - 55,
                top: heart.offset.dy - 55,
                child: _Heart(key: ObjectKey(heart.id)),
              ),
          ],
        ),
      ),
    ),
  );
}

class _Heart extends StatelessWidget {
  const _Heart({super.key});
  @override
  Widget build(BuildContext context) {
    const icon = Icon(Icons.favorite, size: 110, color: Colors.redAccent);
    if (MediaQuery.disableAnimationsOf(context)) return icon;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 620),
      builder: (_, t, child) => Transform.scale(
        scale: .2 + 1.05 * Curves.elasticOut.transform(t),
        child: Opacity(opacity: Curves.easeOut.transform(t), child: child),
      ),
      child: icon,
    );
  }
}

class ClipStatus extends StatelessWidget {
  const ClipStatus({super.key, required this.stage, required this.retry});
  final ClipStage? stage;
  final VoidCallback retry;
  @override
  Widget build(BuildContext context) {
    final failed = stage == ClipStage.failed;
    final caption = switch (stage) {
      ClipStage.details => tr('shorts.details'),
      ClipStage.stream => tr('shorts.stream'),
      ClipStage.playing => null,
      ClipStage.failed => tr('shorts.failed'),
      null => tr('shorts.preparing'),
    };
    final status = caption == null
        ? null
        : Column(
            key: ValueKey(stage),
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!failed)
                const SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              const SizedBox(height: 10),
              Text(
                caption,
                style: const TextStyle(color: Colors.white70, fontSize: 12),
                textAlign: TextAlign.center,
              ),
              if (failed)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: TextButton(
                    onPressed: retry,
                    child: Text(tr('pages.shorts.item.text_b8784c8d')),
                  ),
                ),
            ],
          );
    final duration = AppMotion.duration(context, AppMotion.feedback);
    return IgnorePointer(
      ignoring: !failed,
      child: ExcludeFocus(
        excluding: !failed,
        child: ExcludeSemantics(
          excluding: caption == null,
          child: Center(
            child: duration == Duration.zero
                ? status
                : AnimatedSwitcher(
                    duration: duration,
                    switchInCurve: AppMotion.out,
                    child: status,
                  ),
          ),
        ),
      ),
    );
  }
}
