import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/common/widgets/dialog/dialog.dart';
import 'package:pilinarafuture/i18n/strings.dart';

class DiscardGuard extends StatefulWidget {
  const DiscardGuard({
    super.key,
    required this.sheet,
    required this.changed,
    required this.child,
  });
  final bool Function() changed;
  final Widget child;
  final DraggableScrollableController sheet;
  @override
  State<DiscardGuard> createState() => _DiscardGuardState();
}

class _DiscardGuardState extends State<DiscardGuard> {
  bool pending = false;
  Future<void> close() async {
    if (pending || ModalRoute.of(context)?.isCurrent != true) return;
    pending = true;
    try {
      if (widget.changed() &&
          !await showConfirmDialog(
            context: context,
            title: Text(tr('publish.discard')),
          )) {
        return;
      }
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.pop(context);
      }
    } finally {
      pending = false;
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) close();
    },
    child: NotificationListener<DraggableScrollableNotification>(
      onNotification: (n) {
        if (n.depth == 0 &&
            n.extent == n.minExtent &&
            widget.sheet.isAttached) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted &&
                widget.sheet.isAttached &&
                widget.sheet.size <= n.minExtent + 0.001) {
              widget.sheet.jumpTo(1);
              close();
            }
          });
        }
        return false;
      },
      child: widget.child,
    ),
  );
}
