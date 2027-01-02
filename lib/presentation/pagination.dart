import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/presentation/page_model.dart';

/// A sliver can lay out its last child more than once in a frame. Only
/// advance the list that requested the read, after layout has completed.
final class PageTail {
  PageTail(this._model, {required this.enabled});
  final ListQuery<Object?, Object?> _model;
  final bool Function() enabled;
  bool _queued = false;

  bool get _ready =>
      !_model.disposed && !_model.isEnd && !_model.isLoading && enabled();

  void schedule() {
    if (_queued || !_ready) return;
    final rows = _model.loadingState.peek().dataOrNull;
    final page = _model.page;
    _queued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _queued = false;
      if (_ready &&
          _model.page == page &&
          identical(_model.loadingState.peek().dataOrNull, rows)) {
        _model.onLoadMore();
      }
    });
  }
}

class PaginationButton extends StatelessWidget {
  const PaginationButton({
    super.key,
    required this.busy,
    required this.onPressed,
    this.retry = false,
    this.label,
  });
  final bool busy;
  final bool retry;
  final String? label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final animate =
        busy &&
        !MediaQuery.disableAnimationsOf(context) &&
        TickerMode.valuesOf(context).enabled;
    return FilledButton.tonalIcon(
      onPressed: busy ? null : onPressed,
      icon: animate
          ? const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(
              busy
                  ? Icons.hourglass_empty
                  : retry
                  ? Icons.refresh
                  : Icons.keyboard_double_arrow_down,
              size: 18,
            ),
      label: Text(
        busy
            ? tr('pagination.loading')
            : retry
            ? tr('pagination.retry')
            : label ?? tr('pagination.resume'),
      ),
    );
  }
}
