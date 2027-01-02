import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/tokens.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/video.dart';

class FirstFrameCover extends StatelessWidget {
  const FirstFrameCover({super.key, required this.frame, required this.child});

  final FirstFrame frame;
  final Widget child;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: frame,
    child: child,
    builder: (context, ready, cover) {
      if (MediaQuery.disableAnimationsOf(context)) {
        return ready ? const SizedBox.shrink() : cover!;
      }
      return AnimatedSwitcher(
        duration: AppMotion.feedback,
        switchOutCurve: Curves.easeIn,
        child: ready ? null : cover,
      );
    },
  );
}

/// One gate per detail page. The shared player can already have completed its
/// first-frame future for another video, or still expose a 1x1 idle texture.
class FirstFrame extends ValueNotifier<bool> {
  FirstFrame({PerformanceMonitor? monitor})
    : _picture = (monitor ?? appPerformance).begin(Operation.firstPicture),
      super(false);

  final TraceSpan? _picture;

  /// Cover gates can terminate on error or cancellation. Only a decoded frame
  /// is safe to substitute for the still in a Live Photo.
  bool get rendered => _rendered;
  bool _rendered = false;

  /// Only work launched before the first complete picture belongs here.
  T loading<T>(T Function() start) {
    final picture = _picture;
    return picture == null ? start() : picture.run(start);
  }

  VoidCallback? _detach;
  int _revision = 0;

  void attach(VideoController output, bool Function() current) {
    watch(
      rendered: output.waitUntilFirstFrameRendered,
      output: Listenable.merge([output.id, output.rect]),
      sizes: output.player.stream.size,
      hasPicture: () {
        if (!current()) return false;
        if (kIsWeb) return true;
        final rect = output.rect.value;
        final state = output.player.state;
        return output.id.value != null &&
            rect != null &&
            rect.width > 1 &&
            rect.height > 1 &&
            state.width > 0 &&
            state.height > 0;
      },
    );
  }

  void watch({
    required Future<void> rendered,
    required Listenable output,
    required Stream<(int, int)> sizes,
    required bool Function() hasPicture,
  }) {
    if (value) return;
    _stop();
    final revision = _revision;
    rendered.then(
      (_) {
        if (_revision != revision) return;
        void check() {
          if (_revision == revision && hasPicture()) {
            _finish(Outcome.success);
          }
        }

        output.addListener(check);
        final subscription = sizes.listen((_) => check());
        _detach = () {
          output.removeListener(check);
          subscription.cancel();
        };
        check();
      },
      onError: (Object error, StackTrace stack) {
        if (_revision == revision) _finish(Outcome.failed);
      },
    );
  }

  void _stop() {
    _revision++;
    _detach?.call();
    _detach = null;
  }

  void fail() => _finish(Outcome.failed);
  void finish() => _finish(Outcome.cancelled);

  void _finish(Outcome outcome) {
    if (value) return;
    _rendered = outcome == Outcome.success;
    _picture?.end(outcome);
    _stop();
    value = true;
  }

  @override
  void dispose() {
    _picture?.end(Outcome.cancelled);
    _stop();
    super.dispose();
  }
}
