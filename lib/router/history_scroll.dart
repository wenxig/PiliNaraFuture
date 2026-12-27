import 'package:flutter/widgets.dart';

/// Store only numeric offsets in the browser entry. A tab may build before its
/// data arrives, so wait for the real list before applying the saved offset.
class HistoryScroll extends StatefulWidget {
  const HistoryScroll({
    super.key,
    required this.controller,
    required this.ready,
    required this.read,
    required this.save,
    required this.child,
    this.loadMore,
  });
  final ScrollController controller;
  final bool ready;
  final double Function() read;
  final ValueChanged<double> save;
  final Widget child;
  final Future<bool> Function()? loadMore;

  @override
  State<HistoryScroll> createState() => _HistoryScrollState();
}

class _HistoryScrollState extends State<HistoryScroll> {
  bool started = false;
  bool restoring = false;
  @override
  void initState() {
    super.initState();
    schedule();
  }

  @override
  void didUpdateWidget(HistoryScroll oldWidget) {
    super.didUpdateWidget(oldWidget);
    schedule();
  }

  void schedule() {
    if (started || !widget.ready) return;
    started = true;
    final target = widget.read();
    if (target <= 0) return;
    restoring = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // Cap automatic pagination even for corrupted or forged history state.
      for (
        var i = 0;
        mounted && restoring && widget.controller.hasClients;
        i++
      ) {
        final pos = widget.controller.position;
        if (target <= pos.maxScrollExtent ||
            i >= 10 ||
            widget.loadMore == null ||
            !await widget.loadMore!()) {
          break;
        }
        await WidgetsBinding.instance.endOfFrame;
      }
      if (!mounted || !restoring || !widget.controller.hasClients) return;
      final pos = widget.controller.position;
      pos.jumpTo(target.clamp(pos.minScrollExtent, pos.maxScrollExtent));
      restoring = false;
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
            if (event is ScrollEndNotification && !restoring && widget.ready) {
              widget.save(event.metrics.pixels);
            }
          }
          return false;
        },
        child: widget.child,
      );
}
