import 'package:flutter/widgets.dart';

abstract interface class ScrollHistory {
  double scrollOffset(RouteSettings? owner, String tab);
  void saveOffset(RouteSettings? owner, String tab, double pixels);
}

/// Store only numeric offsets in the browser entry. A tab may build before its
/// data arrives, so wait for the real list before applying the saved offset.
class HistoryScroll extends StatelessWidget {
  const HistoryScroll({
    super.key,
    required this.controller,
    required this.ready,
    required this.tab,
    required this.child,
    this.loadMore,
  });
  final ScrollController controller;
  final bool ready;
  final String tab;
  final Widget child;
  final Future<bool> Function()? loadMore;

  @override
  Widget build(BuildContext context) {
    final Object? history = Router.maybeOf<Object?>(context)?.routerDelegate;
    final owner = ModalRoute.settingsOf(context);
    if (history is! ScrollHistory || owner == null) return child;
    return _RestorableScroll(
      key: ValueKey((history, owner, controller, tab)),
      history: history,
      owner: owner,
      scroll: this,
    );
  }
}

class _RestorableScroll extends StatefulWidget {
  const _RestorableScroll({
    required super.key,
    required this.history,
    required this.owner,
    required this.scroll,
  });

  final ScrollHistory history;
  final RouteSettings owner;
  final HistoryScroll scroll;

  @override
  State<_RestorableScroll> createState() => _HistoryScrollState();
}

class _HistoryScrollState extends State<_RestorableScroll> {
  HistoryScroll get scroll => widget.scroll;

  bool started = false;
  bool restoring = false;
  @override
  void initState() {
    super.initState();
    schedule();
  }

  @override
  void didUpdateWidget(_RestorableScroll oldWidget) {
    super.didUpdateWidget(oldWidget);
    schedule();
  }

  void schedule() {
    if (started || !scroll.ready) return;
    started = true;
    final target = widget.history.scrollOffset(widget.owner, scroll.tab);
    if (target <= 0) return;
    restoring = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        // Cap automatic pagination even for corrupted or forged history state.
        for (
          var i = 0;
          mounted && restoring && scroll.controller.hasClients;
          i++
        ) {
          final pos = scroll.controller.position;
          if (target <= pos.maxScrollExtent ||
              i >= 10 ||
              scroll.loadMore == null ||
              !await scroll.loadMore!()) {
            break;
          }
          await WidgetsBinding.instance.endOfFrame;
        }
        if (!mounted || !restoring || !scroll.controller.hasClients) return;
        final pos = scroll.controller.position;
        pos.jumpTo(target.clamp(pos.minScrollExtent, pos.maxScrollExtent));
      } finally {
        restoring = false;
      }
    });
  }

  @override
  Widget build(BuildContext context) =>
      NotificationListener<ScrollNotification>(
        onNotification: (event) {
          if (event.depth == 0 && event.metrics.axis == Axis.vertical) {
            if (event is ScrollStartNotification && event.dragDetails != null) {
              restoring = false;
            }
            if (event is ScrollEndNotification && !restoring && scroll.ready) {
              widget.history.saveOffset(
                widget.owner,
                scroll.tab,
                event.metrics.pixels,
              );
            }
          }
          return false;
        },
        child: scroll.child,
      );
}
