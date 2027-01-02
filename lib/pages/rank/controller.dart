import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/tabs.dart';
import 'package:pilinarafuture/models/common/rank_type.dart';
import 'package:pilinarafuture/presentation/refresh_tabs.dart';
import 'package:pilinarafuture/runtime/view_model.dart';

final class RankController extends ViewModel with RefreshTabs<RankType> {
  RankController(this._vsync);
  final TickerProvider _vsync;
  late final TabController tabController;
  @override
  RankType get activeTab => RankType.values[tabController.index];
  @override
  void initialize() {
    super.initialize();
    tabController = AppTabController(
      length: RankType.values.length,
      vsync: _vsync,
    );
  }

  @override
  void release() {
    tabController.dispose();
    super.release();
  }
}
