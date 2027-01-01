import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/tabs.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/http/member.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/follow_order_type.dart';
import 'package:pilinarafuture/models/member/tags.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';

final class FollowController extends ViewModel {
  FollowController(
    this.vsync,
    int? userId,
    String? userName, {
    this._load = MemberHttp.followUpTags,
  }) : mid = userId ?? activeAccounts.main.mid,
       name = signal(userName);

  final Future<LoadingState<List<MemberTagItemModel>>> Function() _load;
  final _account = activeAccounts.main;
  final TickerProvider vsync;
  final int mid;
  final Signal<String?> name;
  bool get isOwner => mid == _account.mid;
  bool get current => !disposed && identical(activeAccounts.main, _account);
  final followState = signal(LoadingState<List<MemberTagItemModel>>.loading());
  List<MemberTagItemModel> get tabs =>
      followState.peek().dataOrNull ?? const [];
  TabController? tabController;
  late final orderType = signal(Pref.followOrderType);
  final _pending = <int>{};
  int _read = 0;

  void toggleOrderType() {
    final FollowOrderType type = orderType.peek() == .def ? .attention : .def;
    orderType.value = type;
    prefs.write(K.followOrderType.to(type.index));
  }

  @override
  void initialize() {
    super.initialize();
    if (isOwner) {
      queryFollowUpTags();
    } else if (name.peek() == null) {
      _queryUserName();
    }
  }

  Future<void> _queryUserName() async {
    final res = await MemberHttp.memberCardInfo(mid: mid);
    if (current) name.value = res.dataOrNull?.card?.name;
  }

  Future<void> queryFollowUpTags() async {
    final read = ++_read;
    final res = await _load();
    if (!current || read != _read) return;
    if (res case Success(:final response)) {
      final seen = <int?>{null};
      _replace([
        MemberTagItemModel(
          name: tr('pages.follow.child.child_view.text_0adf394c'),
        ),
        for (final tag in response)
          if (seen.add(tag.tagid)) tag,
      ]);
    } else {
      followState.value = res;
    }
  }

  /// Keep the group under the user's finger when a sibling is moved or removed.
  void _replace(List<MemberTagItemModel> next) {
    final old = tabController;
    final selected = old == null ? null : tabs[old.index].tagid;
    final index = next.indexWhere((item) => item.tagid == selected);
    tabController = AppTabController(
      initialIndex: index >= 0
          ? index
          : (old?.index ?? 0).clamp(0, next.length - 1),
      length: next.length,
      vsync: vsync,
    );
    old?.dispose();
    followState.value = Success(List.unmodifiable(next));
  }

  void reorder(Iterable<MemberTagItemModel> order) {
    if (!current || tabs.isEmpty) return;
    final remaining = {for (final item in tabs) item.tagid: item};
    _replace([
      for (final item in order) ?remaining.remove(item.tagid),
      ...remaining.values,
    ]);
  }

  void updateTotal(int? total) {
    if (!current ||
        tabs.isEmpty ||
        total == null ||
        tabs.first.count == total) {
      return;
    }
    tabs.first.count = total;
    followState.notifyMutation();
  }

  void onCreateFavTag(({int tagid, String tagName}) res) {
    if (!current) return;
    if (followState.peek().isSuccess) {
      if (tabs.any((item) => item.tagid == res.tagid)) return;
      _replace([...tabs, MemberTagItemModel.fromCreate(res)]);
    } else {
      followState.value = LoadingState.loading();
      queryFollowUpTags();
    }
  }

  Future<void> onUpdateTag(MemberTagItemModel item, String tagName) =>
      _change(item, () => MemberHttp.updateFollowTag(item.tagid!, tagName), () {
        item.name = tagName;
        followState.notifyMutation();
        SmartDialog.showToast(tr('pages.follow.controller.showtoast_3602152b'));
      });

  Future<void> onDelTag(MemberTagItemModel item) =>
      _change(item, () => MemberHttp.delFollowTag(item.tagid!), () {
        _replace([...tabs]..remove(item));
        SmartDialog.showToast(tr('pages.follow.controller.showtoast_5223f91b'));
      });

  Future<void> _change(
    MemberTagItemModel item,
    Future<LoadingState<void>> Function() send,
    VoidCallback commit,
  ) async {
    final id = item.tagid;
    if (!current || id == null || !tabs.contains(item) || !_pending.add(id)) {
      return;
    }
    try {
      final res = await send();
      if (!current || !tabs.contains(item)) return;
      if (res.isSuccess) {
        commit();
      } else {
        res.toast();
      }
    } finally {
      _pending.remove(id);
    }
  }

  @override
  void release() {
    tabController?.dispose();
    tabController = null;
    super.release();
  }
}
