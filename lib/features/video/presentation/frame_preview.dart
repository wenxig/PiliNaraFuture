import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/domain/in_flight.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/observability/performance.dart';

/// Own the native image through both dialog exit and PNG encoding. A tap and
/// a keyboard shortcut on the same player share one preview and save.
final class FramePreview {
  final _pending = InFlight<Object, void>.identity();

  Future<void> show(
    BuildContext context, {
    required Object owner,
    required Future<ui.Image?> Function() capture,
    required Future<void> Function(ui.Image) save,
    required bool Function() current,
    required void Function(String) notify,
  }) => _pending.run(owner, () async {
    if (!context.mounted || !current()) return;
    final page = ModalRoute.of(context);
    ui.Image? image;
    var saving = false;
    try {
      notify(tr('plugin.pl_player.controller.showtoast_3b97d1b4'));
      final captured = image = await appPerformance.measure(
        Operation.frameCapture,
        capture,
        classify: (image) => image == null ? .failed : .success,
      );
      if (!context.mounted || !(page?.isCurrent ?? true) || !current()) return;
      if (captured == null) {
        notify(tr('plugin.pl_player.controller.showtoast_aa647720'));
        return;
      }
      notify(tr('plugin.pl_player.controller.showtoast_bc53f83d'));
      final navigator = Navigator.of(context);
      final route = appDialogRoute<bool>(
        context: context,
        requestFocus: true,
        builder: (context) => _Preview(image: captured),
      );
      final confirmed = await navigator.push(route);
      await route.completed;
      if (confirmed != true) return;
      saving = true;
      await save(captured);
    } catch (_) {
      if (context.mounted) {
        notify(
          saving
              ? tr('plugin.pl_player.controller.showtoast_6309a3bb')
              : tr('plugin.pl_player.controller.showtoast_aa647720'),
        );
      }
    } finally {
      image?.dispose();
    }
  });
}

class _Preview extends StatelessWidget {
  const _Preview({required this.image});
  final ui.Image image;
  @override
  Widget build(BuildContext context) {
    void confirm() => finishRoute(context, true);
    return Focus(
      autofocus: true,
      onKeyEvent: (_, event) {
        if (event is KeyDownEvent &&
            (event.logicalKey == .keyS ||
                event.logicalKey == .enter ||
                event.logicalKey == .numpadEnter)) {
          confirm();
          return .handled;
        }
        return .ignored;
      },
      child: Semantics(
        button: true,
        label: tr('plugin.pl_player.controller.showtoast_bc53f83d'),
        child: GestureDetector(
          onTap: confirm,
          child: Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.only(right: 12),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: min(MediaQuery.widthOf(context) / 3, 350),
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(
                      width: 5,
                      color: ColorScheme.of(context).surface,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(5),
                    child: RawImage(image: image),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
