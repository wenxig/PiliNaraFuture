import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/scaffold/sheet_history.dart';
import 'package:pilinarafuture/design/motion/panel.dart';

/// One local history entry per session. The route and the visual surface can
/// both end first. A replacement must not leave the old entry in the route.
class MiniScaffold extends StatefulWidget {
  const MiniScaffold({super.key, required this.body});
  final Widget body;

  static MiniScaffoldState of(BuildContext context) => maybeOf(context)!;
  static MiniScaffoldState? maybeOf(BuildContext context) =>
      context.findAncestorStateOfType<MiniScaffoldState>();

  @override
  State<MiniScaffold> createState() => MiniScaffoldState();
}

class MiniScaffoldState extends State<MiniScaffold> {
  _Panel? _active;

  void closeBottomSheet() => _active?.history.remove();

  Future<void> showBottomSheet(
    WidgetBuilder builder, {
    BoxConstraints? constraints,
    bool enableDrag = true,
    double dragHeight = 45,
  }) {
    final route = ModalRoute.of(context)!;
    final previous = _active;
    final panel = _Panel();
    _active = panel;
    previous?.release();
    void finish() {
      if (identical(_active, panel)) {
        setState(() => _active = null);
        panel.release();
      }
    }

    panel.history = sheetHistory(
      onRemove: () {
        if (!identical(_active, panel)) return;
        // Back before the first frame must work without ever mounting a child.
        if (panel.surface.currentState case final surface?) {
          surface.dismiss();
        } else {
          finish();
        }
      },
    );
    panel.content = MotionPanel(
      key: panel.surface,
      dragHeight: enableDrag ? dragHeight : null,
      constraints: constraints,
      onClose: panel.history.remove,
      onDismissed: finish,
      builder: builder,
    );
    route.addLocalHistoryEntry(panel.history);
    setState(() {});
    return panel.closed.future;
  }

  @override
  void dispose() {
    final panel = _active;
    _active = null;
    panel?.release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox.expand(
    child: Stack(
      alignment: Alignment.topLeft,
      children: [
        widget.body,
        if (_active case final panel?)
          Positioned.fill(
            child: ClipRect(
              child: Align(
                alignment: Alignment.bottomLeft,
                child: panel.content,
              ),
            ),
          ),
      ],
    ),
  );
}

final class _Panel {
  final surface = GlobalKey<MotionPanelState>();
  final closed = Completer<void>();
  late final LocalHistoryEntry history;
  late final Widget content;

  void release() {
    history.remove();
    closed.complete();
  }
}
