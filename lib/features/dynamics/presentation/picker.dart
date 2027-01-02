import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/debounced_input.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/presentation/page_model.dart';
import 'package:pilinarafuture/utils/extension/scroll_controller_ext.dart';

Future<T?> showComposerPicker<T>(
  BuildContext context, {
  required double offset,
  required Widget Function(ScrollController) builder,
}) => showAppSheet<T>(
  context: context,
  useSafeArea: true,
  isScrollControlled: true,
  constraints: BoxConstraints(
    maxWidth: min(600, MediaQuery.sizeOf(context).shortestSide),
  ),
  builder: (context) => DraggableScrollableSheet(
    expand: false,
    snap: true,
    minChildSize: 0,
    maxChildSize: 1,
    initialChildSize: offset == 0 ? 0.65 : 1,
    initialScrollOffset: offset,
    snapSizes: const [.65],
    builder: (_, controller) => builder(controller),
  ),
);

/// Pagination must use the last submitted term, never a partial new draft.
abstract class ComposerResults<R, T> extends ListPageModel<R, T> {
  String _keyword = '';
  String _draft = '';
  String get keyword => _keyword;

  @override
  void initialize() {
    super.initialize();
    queryData();
  }

  void edit(String draft) {
    _draft = draft;
    pageRead.invalidate();
  }

  Future<void> search(String text) {
    _draft = _keyword = text;
    return onRefresh();
  }

  @override
  Future<void> onLoadMore() =>
      _draft == _keyword ? super.onLoadMore() : Future.value();
}

class ComposerPicker extends StatefulWidget {
  const ComposerPicker({
    super.key,
    required this.hint,
    required this.results,
    required this.child,
    this.scrollController,
    this.onCachePos,
  });
  final String hint;
  final ComposerResults<Object?, Object?> results;
  final ScrollController? scrollController;
  final ValueChanged<double>? onCachePos;
  final Widget child;
  @override
  State<ComposerPicker> createState() => _ComposerPickerState();
}

class _ComposerPickerState extends DebouncedInputState<ComposerPicker, String> {
  final _focus = FocusNode();
  final _draft = TextEditingController();
  int _revision = 0;
  @override
  Duration get duration => const Duration(milliseconds: 300);

  void _edit(String text) {
    _revision++;
    widget.results.edit(text);
    if (text.isEmpty) {
      replaceInput(text);
    } else {
      schedule(text);
    }
  }

  @override
  Future<void> onValueChanged(String value) async {
    final revision = _revision;
    await widget.results.search(value);
    if (!mounted || revision != _revision) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && revision == _revision) {
        widget.scrollController?.jumpToTop();
      }
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    _draft.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        SizedBox(
          height: 35,
          child: Center(
            child: Container(
              width: 32,
              height: 3,
              decoration: BoxDecoration(
                color: theme.colorScheme.outline,
                borderRadius: const BorderRadius.all(Radius.circular(3)),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(left: 16, right: 16, bottom: 5),
          child: TextField(
            focusNode: _focus,
            controller: _draft,
            onChanged: _edit,
            decoration: InputDecoration(
              visualDensity: .standard,
              border: const OutlineInputBorder(
                gapPadding: 0,
                borderSide: BorderSide.none,
                borderRadius: BorderRadius.all(Radius.circular(25)),
              ),
              isDense: true,
              filled: true,
              fillColor: theme.colorScheme.onInverseSurface,
              hintText: widget.hint,
              hintStyle: const TextStyle(fontSize: 14),
              prefixIcon: const Padding(
                padding: EdgeInsets.only(left: 12, right: 4),
                child: Icon(Icons.search, size: 20),
              ),
              prefixIconConstraints: const .new(minHeight: 0, minWidth: 0),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 6,
              ),
              suffixIcon: ValueListenableBuilder(
                valueListenable: _draft,
                builder: (_, value, _) => value.text.isNotEmpty
                    ? IconButton(
                        visualDensity: .compact,
                        iconSize: 16,
                        tooltip: MaterialLocalizations.of(context)
                            .deleteButtonTooltip,
                        onPressed: () {
                          _draft.clear();
                          _edit('');
                        },
                        icon: Icon(
                          Icons.clear,
                          color: theme.colorScheme.onSecondaryContainer,
                        ),
                        style: IconButton.styleFrom(
                          backgroundColor: theme.colorScheme.secondaryContainer,
                          maximumSize: const Size.square(32),
                          minimumSize: const Size.square(32),
                          padding: EdgeInsets.zero,
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
              suffixIconConstraints: const BoxConstraints(
                minHeight: 0,
                minWidth: 0,
              ),
            ),
          ),
        ),

        Expanded(
          child: NotificationListener<ScrollNotification>(
            onNotification: (event) {
              if (event.depth != 0) return false;
              if (event is UserScrollNotification && _focus.hasFocus) {
                _focus.unfocus();
              } else if (event is ScrollEndNotification) {
                widget.onCachePos?.call(event.metrics.pixels);
              }
              return false;
            },
            child: widget.child,
          ),
        ),
      ],
    );
  }
}
