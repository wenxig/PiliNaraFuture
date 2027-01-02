import 'package:flutter/widgets.dart';

import 'package:pilinarafuture/models/common/home_tab_type.dart';
import 'package:pilinarafuture/presentation/refresh_tabs.dart';
import 'package:pilinarafuture/runtime/tab_children.dart';

typedef HomePane = (HomeTabType, RefreshTarget);

/// The tabs only need to register their refresh actions and request a tab
/// switch. They can also be opened as standalone routes without a home view.
class HomePanes extends InheritedWidget {
  const HomePanes({
    super.key,
    required this.targets,
    required this.select,
    required this.preview,
    required super.child,
  });

  final TabChildren<HomeTabType, RefreshTarget> targets;
  final bool Function(HomeTabType) select;
  final bool preview;

  static HomePanes? _of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<HomePanes>();

  static bool previewOf(BuildContext context) => _of(context)?.preview ?? false;

  @override
  bool updateShouldNotify(HomePanes oldWidget) =>
      targets != oldWidget.targets ||
      select != oldWidget.select ||
      preview != oldWidget.preview;
}

/// A kept-alive page can move to a new host while another child is already
/// registered in the old slot. Only release the attachment owned by this page.
mixin HomePaneBinding<W extends StatefulWidget> on State<W> {
  HomePane get homePane;
  HomePanes? _host;
  HomePane? _bound;
  VoidCallback? _detach;

  bool get homePreview => _host?.preview ?? false;
  bool selectHomeTab(HomeTabType type) => _host?.select(type) ?? false;

  void _sync(HomePanes? host) {
    final previous = _host;
    _host = host;
    final next = host == null ? null : homePane;
    if (previous?.targets == host?.targets &&
        next?.$1 == _bound?.$1 &&
        identical(next?.$2, _bound?.$2)) {
      return;
    }
    _detach?.call();
    _bound = next;
    _detach = next == null ? null : host!.targets.attach(next.$1, next.$2);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync(HomePanes._of(context));
  }

  @override
  void didUpdateWidget(covariant W oldWidget) {
    super.didUpdateWidget(oldWidget);
    // An inherited host can change in the very same frame as the child.
    // Re-registering with the old host could replace a new occupant there.
    _sync(HomePanes._of(context));
  }

  @override
  void dispose() {
    _detach?.call();
    super.dispose();
  }
}
