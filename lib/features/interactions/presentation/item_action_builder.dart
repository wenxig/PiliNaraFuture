import 'package:flutter/widgets.dart';

import 'package:pilinarafuture/features/interactions/application/item_actions.dart';

class ItemActionBuilder<K extends Object, T extends Object>
    extends StatefulWidget {
  const ItemActionBuilder({
    super.key,
    required this.actions,
    required this.id,
    required this.model,
    required this.builder,
  });

  final ItemActions<K, T> actions;
  final K id;
  final T model;
  final Widget Function(BuildContext, ItemAction<K, T>) builder;

  @override
  State<ItemActionBuilder<K, T>> createState() =>
      _ItemActionBuilderState<K, T>();
}

class _ItemActionBuilderState<K extends Object, T extends Object>
    extends State<ItemActionBuilder<K, T>> {
  late ItemAction<K, T> _action;
  void _attach() {
    _action = widget.actions.attach(
      widget.id,
      widget.model,
      () => setState(() {}),
    );
  }

  @override
  void initState() {
    super.initState();
    _attach();
  }

  @override
  void didUpdateWidget(ItemActionBuilder<K, T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.actions != oldWidget.actions ||
        widget.id != oldWidget.id ||
        !identical(widget.model, oldWidget.model)) {
      _action.detach();
      _attach();
    }
  }

  @override
  void dispose() {
    _action.detach();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _action);
}
