import 'package:flutter/widgets.dart';

import 'package:pilinarafuture/common/widgets/gesture/tap_gesture_recognizer.dart';
import 'package:pilinarafuture/domain/latest_intent.dart';

/// InlineSpan leaves the lifetime of recognizers to its owner. Links belong
/// to the current text tree. An in-flight navigation belongs to its item.
abstract class LinkedContent extends StatefulWidget {
  const LinkedContent({super.key});
  Object get linkOwner;
  Widget buildContent(BuildContext context, TextLinks links);

  @override
  State<LinkedContent> createState() => _LinkedContentState();
}

final class _LinkedContentState extends State<LinkedContent> {
  final _links = TextLinks._();

  @override
  void didUpdateWidget(LinkedContent oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.linkOwner, widget.linkOwner)) {
      _links._intent?.cancel();
    }
  }

  @override
  Widget build(BuildContext context) {
    _links._release();
    return widget.buildContent(context, _links);
  }

  @override
  void dispose() {
    _links._intent?.cancel();
    _links._release();
    super.dispose();
  }
}

final class TextLinks {
  TextLinks._();
  List<NoDeadlineTapGestureRecognizer>? _active;
  LatestIntent? _intent;

  NoDeadlineTapGestureRecognizer tap() {
    final recognizer = NoDeadlineTapGestureRecognizer(debugOwner: this);
    (_active ??= []).add(recognizer);
    return recognizer;
  }

  /// A later navigation, a different row or teardown supersedes this action.
  bool Function() begin() => (_intent ??= LatestIntent()).begin();

  void _release() {
    final links = _active;
    if (links == null) return;
    for (final link in links) {
      link.dispose();
    }
    links.clear();
  }
}

class LinkBuilder extends LinkedContent {
  const LinkBuilder({
    super.key,
    required this.linkOwner,
    required this.builder,
  });

  /// Capture the row at layout time. A later owner rebuild must not look up
  /// a stale index in a list that has meanwhile been reordered or shortened.
  static IndexedWidgetBuilder forItems<T extends Object>(
    List<T> items,
    Widget Function(BuildContext, T, TextLinks) build,
  ) => (_, index) {
    final row = items[index];
    return LinkBuilder(
      linkOwner: row,
      builder: (context, links) => build(context, row, links),
    );
  };

  @override
  final Object linkOwner;
  final Widget Function(BuildContext, TextLinks) builder;

  @override
  Widget buildContent(BuildContext context, TextLinks links) =>
      builder(context, links);
}
