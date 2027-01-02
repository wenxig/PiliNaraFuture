import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/scroll_physics.dart'
    show tabBarView;
import 'package:pilinarafuture/common/widgets/view_safe_area.dart';
import 'package:pilinarafuture/design/motion/disclosure.dart';
import 'package:pilinarafuture/design/motion/tabs.dart';
import 'package:pilinarafuture/features/search/presentation/input.dart';
import 'package:pilinarafuture/features/search/presentation/results.dart';
import 'package:pilinarafuture/runtime/view_model.dart';

class TabbedSearch<M extends SearchResults<Object?, Object?>>
    extends StatefulWidget {
  const TabbedSearch({
    required this.create,
    required this.label,
    required this.body,
    this.hint,
    this.initialIndex = 0,
    this.initialKeyword,
    this.allowEmpty = false,
    this.placeholder,
    this.openDirectly,
    this.onLocation,
    super.key,
  });

  final List<M> Function() create;
  final String Function(M model, String count) label;
  final Widget Function(M model) body;
  final String? hint;
  final int initialIndex;
  final String? initialKeyword;
  final bool allowEmpty;
  final Widget? placeholder;
  final bool Function(String text)? openDirectly;
  final void Function(BuildContext, String, int)? onLocation;

  @override
  State<TabbedSearch<M>> createState() => _TabbedSearchState<M>();
}

class _TabbedSearchState<M extends SearchResults<Object?, Object?>>
    extends State<TabbedSearch<M>>
    with SingleTickerProviderStateMixin, ModelOwner, SearchInput {
  late final List<M> _sections;
  late final TabController _tabs;
  String? _query;
  (String, int)? _reported;

  @override
  void initState() {
    super.initState();
    _sections = widget.create().map(own<M>).toList(growable: false);
    _tabs = AppTabController(
      length: _sections.length,
      initialIndex: widget.initialIndex,
      vsync: this,
    )..addListener(_report);
    onDispose(_tabs.dispose);
    final text = widget.initialKeyword ?? '';
    if (text.isNotEmpty || widget.allowEmpty) {
      draft.text = text;
      _query = text;
      _load(text);
    }
  }

  void _report() {
    if (!mounted || widget.onLocation == null) return;
    final location = (_query ?? '', _tabs.index);
    if (_reported == location) return;
    _reported = location;
    widget.onLocation!(context, location.$1, location.$2);
  }

  void _load(String text) {
    for (final section in _sections) {
      section.search(text);
    }
  }

  @override
  void submit(String text) {
    if (text.isEmpty && !widget.allowEmpty) return;
    if (widget.openDirectly?.call(text) ?? false) return;
    if (_query == null) {
      setState(() => _query = text);
    } else {
      _query = text;
    }
    _load(text);
    _report();
  }

  @override
  void clearSearch() {
    if (_query == null || _query!.isEmpty) return;
    if (widget.allowEmpty) {
      submit('');
      return;
    }
    for (final section in _sections) {
      section.clearQuery();
    }
    setState(() => _query = null);
    _report();
  }

  @override
  Widget build(BuildContext context) => SimpleScaffold(
    appBar: searchAppBar(
      hint: widget.hint,
      autofocus: widget.initialKeyword == null,
    ),
    body: ViewSafeArea(
      child: DisclosureMotion(
        open: _query != null,
        builder: (context, progress, child) => Stack(
          fit: StackFit.expand,
          children: [
            if (progress < 1 && widget.placeholder != null)
              IgnorePointer(
                ignoring: _query != null,
                child: Opacity(
                  opacity: 1 - progress,
                  child: widget.placeholder,
                ),
              ),
            if (progress > 0)
              IgnorePointer(
                ignoring: _query == null,
                child: ExcludeSemantics(
                  excluding: _query == null,
                  child: Opacity(
                    opacity: progress,
                    child: Transform.translate(
                      offset: Offset(0, 8 * (1 - progress)),
                      child: child,
                    ),
                  ),
                ),
              ),
          ],
        ),
        child: Column(
          children: [
            TabBar(
              controller: _tabs,
              tabs: [
                for (final model in _sections)
                  SignalBuilder(
                    builder: (_) => Tab(
                      text: widget.label(
                        model,
                        model.total.value?.toString() ?? '',
                      ),
                    ),
                  ),
              ],
              onTap: (index) {
                if (!_tabs.indexIsChanging) _sections[index].animateToTop();
              },
            ),
            Expanded(
              child: tabBarView(
                controller: _tabs,
                children: _sections.map(widget.body).toList(),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
