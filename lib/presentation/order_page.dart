import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/reorder_mixin.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/pages.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/domain/order_draft.dart';
import 'package:pilinarafuture/i18n/strings.dart';

/// The owner receives an ordered copy only after persistence succeeds. The editor
/// never mutates a controller, paginated source, or another open route.
Future<List<T>?> editOrder<T extends Object>(
  BuildContext context, {
  required String title,
  required Iterable<T> items,
  required Object Function(T) identity,
  required Widget Function(BuildContext, T, int) row,
  required Future<LoadingState<void>> Function(OrderDraft<T>) save,
  bool Function()? active,
  Widget? header,
  VoidCallback? lockedFirst,
  Future<List<T>?> Function()? loadMore,
}) {
  final draft = OrderDraft(items, identity);
  return openPage<List<T>>(
    context,
    (_) => _OrderPage(
      title: title,
      draft: draft,
      row: row,
      active: active,
      save: save,
      header: header,
      lockedFirst: lockedFirst,
      loadMore: loadMore,
    ),
  );
}

class _OrderPage<T extends Object> extends StatefulWidget {
  const _OrderPage({
    required this.title,
    required this.draft,
    required this.row,
    required this.active,
    required this.save,
    required this.header,
    required this.lockedFirst,
    required this.loadMore,
  });
  final bool Function()? active;
  final String title;
  final OrderDraft<T> draft;
  final Widget Function(BuildContext, T, int) row;
  final Widget? header;
  final VoidCallback? lockedFirst;
  final Future<LoadingState<void>> Function(OrderDraft<T>) save;
  final Future<List<T>?> Function()? loadMore;

  @override
  State<_OrderPage<T>> createState() => _OrderPageState<T>();
}

class _OrderPageState<T extends Object> extends State<_OrderPage<T>>
    with ReorderMixin {
  bool _saving = false;
  bool _loading = false;
  bool _end = false;
  OrderDraft<T> get draft => widget.draft;

  bool _isCurrent() {
    if (!mounted) return false;
    if (widget.active?.call() == false) {
      dismissRoute(context);
      return false;
    }
    return true;
  }

  void _move(int from, int to) {
    if (_saving || from == to) return;
    if ((from == 0 || to == 0) && widget.lockedFirst != null) {
      widget.lockedFirst!();
      return;
    }
    setState(() => draft.move(from, to));
  }

  Future<void> _append() async {
    final fetch = widget.loadMore;
    if (_saving || _loading || _end || fetch == null || !_isCurrent()) return;
    setState(() => _loading = true);
    try {
      final page = await fetch();
      if (!mounted) return;
      if (page == null) {
        _end = true;
      } else {
        draft.append(page);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    if (_saving || _loading || !_isCurrent()) return;
    if (!draft.changed) {
      dismissRoute(context);
      return;
    }
    setState(() => _saving = true);
    try {
      final LoadingState<void> result;
      try {
        result = await widget.save(draft);
      } catch (_) {
        if (_isCurrent()) SmartDialog.showToast(tr('order.failed'));
        return;
      }
      if (!mounted || !_isCurrent()) return;
      if (result.isSuccess) {
        finishRoute(context, draft.snapshot());
        SmartDialog.showToast(tr('order.saved'));
      } else {
        result.toast();
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope<List<T>>(
    canPop: !_saving,
    child: SimpleScaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          if (draft.length > 0)
            TextButton(
              onPressed: _saving || _loading ? null : _save,
              child: Text(tr('order.done')),
            ),
          const SizedBox(width: 16),
        ],
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: AbsorbPointer(
              absorbing: _saving,
              child: NotificationListener<ScrollEndNotification>(
                onNotification: (event) {
                  if (event.depth == 0 && event.metrics.extentAfter <= 300) {
                    _append();
                  }
                  return false;
                },
                child: ReorderableListView.builder(
                  onReorderItem: _move,
                  proxyDecorator: proxyDecorator,
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding:
                      MediaQuery.viewPaddingOf(context).copyWith(top: 0) +
                      const EdgeInsets.only(bottom: 100),
                  header: widget.header,
                  itemCount: draft.length,
                  itemBuilder: (context, index) => KeyedSubtree(
                    key: ValueKey(draft.keyAt(index)),
                    child: widget.row(context, draft[index], index),
                  ),
                ),
              ),
            ),
          ),
          if (_loading || _saving) const LinearProgressIndicator(),
        ],
      ),
    ),
  );
}
