import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/tokens.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/i18n/strings.dart';

class MultiSelectDialog<T> extends _Choices<T, Set<T>> {
  MultiSelectDialog({
    super.key,
    required super.initValues,
    required super.values,
    required String title,
  }) : super(title: Text(title));

  @override
  Set<T> result(Set<T> choices) => choices.toSet();
}

class OrderedMultiSelectDialog<T> extends _Choices<T, List<T>> {
  const OrderedMultiSelectDialog({
    super.key,
    required super.initValues,
    required super.values,
    required super.title,
    super.subtitleBuilder,
    super.minSelections,
  }) : super(ordered: true);

  @override
  List<T> result(Set<T> choices) => choices.toList();
}

sealed class _Choices<T, R> extends StatefulWidget {
  const _Choices({
    super.key,
    required this.initValues,
    required this.values,
    required this.title,
    this.subtitleBuilder,
    this.minSelections = 0,
    this.ordered = false,
  });

  final Iterable<T> initValues;
  final Widget title;
  final Map<T, String> values;
  final Widget? Function(BuildContext, T)? subtitleBuilder;
  final int minSelections;
  final bool ordered;

  R result(Set<T> choices);

  @override
  State<_Choices<T, R>> createState() => _ChoicesState<T, R>();
}

class _ChoicesState<T, R> extends State<_Choices<T, R>> {
  late final _selected = widget.initValues.toSet();

  void _toggle(T key) {
    if (!_selected.remove(key)) _selected.add(key);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final enough = _selected.length >= widget.minSelections;
    final positions = <T, int>{
      if (widget.ordered)
        for (final (i, key) in _selected.indexed) key: i + 1,
    };
    return AlertDialog(
      clipBehavior: Clip.hardEdge,
      title: widget.title,
      contentPadding: const EdgeInsets.only(top: 12),
      content: Material(
        type: .transparency,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final MapEntry(:key, :value) in widget.values.entries)
                if (widget.ordered)
                  MergeSemantics(
                    key: ValueKey(key),
                    child: Semantics(
                      checked: positions.containsKey(key),
                      child: ListTile(
                        leading: _Rank(positions[key]),
                        dense: true,
                        selected: positions.containsKey(key),
                        selectedColor: theme.colorScheme.secondary,
                        title: Text(value, style: theme.textTheme.titleMedium),
                        subtitle: widget.subtitleBuilder?.call(context, key),
                        onTap: () => setState(() => _toggle(key)),
                      ),
                    ),
                  )
                else
                  StatefulBuilder(
                    key: ValueKey(key),
                    builder: (context, update) => CheckboxListTile(
                      dense: true,
                      value: _selected.contains(key),
                      title: Text(value, style: theme.textTheme.titleMedium),
                      onChanged: (_) => update(() => _toggle(key)),
                    ),
                  ),
            ],
          ),
        ),
      ),
      actionsPadding: const EdgeInsets.only(left: 16, right: 16, bottom: 12),
      actions: [
        TextButton(
          onPressed: () => dismissRoute(context),
          child: Text(
            tr('pages.setting.widgets.multi_select_dialog.text_2cd0f3be'),
            style: TextStyle(color: theme.colorScheme.outline),
          ),
        ),
        TextButton(
          onPressed: enough
              ? () => finishRoute(context, widget.result(_selected))
              : null,
          child: Text(
            enough
                ? tr('pages.setting.widgets.multi_select_dialog.text_fac2a67a')
                : tr(
                    'pages.setting.widgets.ordered_multi_select_dialog.text_7f8bb4f2',
                    [widget.minSelections],
                  ),
          ),
        ),
      ],
    );
  }
}

class _Rank extends StatelessWidget {
  const _Rank(this.position);
  final int? position;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final selected = position != null;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : AppMotion.feedback;
    return AnimatedContainer(
      duration: duration,
      curve: AppMotion.out,
      width: 18,
      height: 18,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(2),
        border: Border.all(
          color: selected ? colors.primary : colors.onSurface,
          width: 1.6,
        ),
        color: selected ? colors.primary : colors.primary.withValues(alpha: 0),
      ),
      child: AnimatedSwitcher(
        duration: duration,
        child: selected
            ? FittedBox(
                key: ValueKey(position),
                fit: BoxFit.scaleDown,
                child: Text(
                  '$position',
                  style: TextStyle(
                    color: colors.onPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    height: 1,
                  ),
                ),
              )
            : null,
      ),
    );
  }
}
