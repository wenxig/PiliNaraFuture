import 'package:extended_nested_scroll_view/extended_nested_scroll_view.dart'
    show ExtendedNestedScrollViewState;
import 'package:flutter/widgets.dart' show Element;

import 'package:pilinarafuture/design/motion/tokens.dart';
import 'package:pilinarafuture/utils/extension/scroll_controller_ext.dart';

extension ExtendedNestedScrollViewStateExt on ExtendedNestedScrollViewState {
  void refresh() {
    if (mounted) {
      (context as Element).markNeedsBuild();
    }
  }

  void animToTop() {
    if (!mounted || !outerController.hasClients) return;
    final position = innerNestedPositions.firstOrNull;
    if (position == null || !position.hasPixels || position.pixels == 0) return;
    if (position.jumpForDistance(position.pixels)) {
      position.localJumpTo(0);
    } else {
      outerController.animateTo(
        outerController.offset,
        curve: AppMotion.out,
        duration: const Duration(milliseconds: 500),
      );
    }
  }
}
