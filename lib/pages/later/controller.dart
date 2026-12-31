import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/dialog/dialog.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/watch_later/presentation/actions.dart';
import 'package:pilinarafuture/http/user.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/later_view_type.dart';
import 'package:pilinarafuture/models/common/video/source_type.dart';
import 'package:pilinarafuture/models_new/later/data.dart';
import 'package:pilinarafuture/models_new/later/list.dart';
import 'package:pilinarafuture/pages/common/common_list_controller.dart'
    show CommonListController;
import 'package:pilinarafuture/pages/common/multi_select/base.dart';
import 'package:pilinarafuture/pages/common/multi_select/multi_select_controller.dart';
import 'package:pilinarafuture/pages/later/base_controller.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/extension/scroll_controller_ext.dart';
import 'package:pilinarafuture/utils/page_utils.dart';

/// 稍后再看移除接口的 aids 参数：跳过没有 aid 的条目，避免把 null 拼成字面量
String laterRemoveAids(Iterable<LaterItemModel> items) =>
    items.map((item) => item.aid).nonNulls.join(',');

mixin BaseLaterController
    on
        CommonListController<LaterData, LaterItemModel>,
        MultiSelectMixin<LaterItemModel>,
        DeleteItemMixin<LaterData, LaterItemModel> {
  ValueChanged<int>? updateCount;

  Future<void> _removeItems(Set<LaterItemModel> removeList) async {
    if (removeList.isEmpty) {
      return;
    }
    final aids = laterRemoveAids(removeList);
    if (aids.isEmpty) {
      return;
    }
    SmartDialog.showLoading(msg: tr('pages.later.controller.msg_7af78bc8'));
    final res = await removeFromWatchLater(aids: aids);
    SmartDialog.dismiss();
    if (res.isSuccess) {
      updateCount?.call(removeList.length);
      await afterDelete(removeList);
      return;
    }
  }

  @override
  void onRemove() {
    _removeItems(allChecked.toSet());
  }

  // single
  void toViewDel(LaterItemModel item) {
    _removeItems({item});
  }
}

class LaterController extends MultiSelectController<LaterData, LaterItemModel>
    with BaseLaterController {
  LaterController(this.laterViewType);
  final LaterViewType laterViewType;

  late final mid = activeAccounts.main.mid;

  final Signal<bool> asc = signal(false);

  final LaterBaseController baseCtr = Get.put(LaterBaseController());

  @override
  Signal<bool> get enableMultiSelect => baseCtr.enableMultiSelect;

  @override
  Signal<int> get rxCount => baseCtr.checkedCount;

  @override
  Future<LoadingState<LaterData>> customGetData() => UserHttp.seeYouLater(
    page: page,
    viewed: laterViewType.type,
    asc: asc.value,
  );

  @override
  void onInit() {
    super.onInit();
    queryData();
  }

  @override
  List<LaterItemModel>? getDataList(response) {
    baseCtr.counts[laterViewType.index] = response.count ?? 0;
    return response.list;
  }

  @override
  void checkIsEnd(int length) {
    if (length >= baseCtr.counts[laterViewType.index]) {
      isEnd = true;
    }
  }

  // 一键清空
  void toViewClear(BuildContext context, [int? cleanType]) {
    String content = switch (cleanType) {
      1 => tr('pages.later.controller.content_60f1fb48'),
      2 => tr('pages.later.controller.content_f80d3a4f'),
      _ => tr('pages.later.controller.content_4c6c5658'),
    };
    showConfirmDialog(
      context: context,
      title: Text(tr('pages.later.controller.text_36f33ada')),
      content: Text(content),
      onConfirm: () async {
        final res = await UserHttp.toViewClear(cleanType);
        if (res.isSuccess) {
          onReload();
          final restTypes = List<LaterViewType>.from(LaterViewType.values)
            ..remove(laterViewType);
          for (final item in restTypes) {
            try {
              Get.find<LaterController>(tag: item.type.toString()).onReload();
            } catch (_) {}
          }
          SmartDialog.showToast(
            tr('pages.later.controller.showtoast_9790c6e7'),
          );
        } else {
          res.toast();
        }
      },
    );
  }

  // 稍后再看播放全部
  void toViewPlayAll() {
    if (loadingState.value case Success(:final response)) {
      if (response == null || response.isEmpty) return;

      for (LaterItemModel item in response) {
        if (item.cid == null || item.pgcLabel?.isNotEmpty == true) {
          continue;
        } else {
          PageUtils.toVideoPage(
            bvid: item.bvid,
            cid: item.cid!,
            cover: item.pic,
            title: item.title,
            dimension: item.dimension,
            extraArguments: {
              'sourceType': SourceType.watchLater,
              'count': baseCtr.counts[LaterViewType.all.index],
              'favTitle': '稍后再看',
              'mediaId': mid,
              'desc': asc.value,
            },
          );
          break;
        }
      }
    }
  }

  @override
  ValueChanged<int>? get updateCount =>
      (count) => baseCtr.counts[laterViewType.index] -= count;

  @override
  Future<void> onReload() {
    scrollController.jumpToTop();
    return super.onReload();
  }
}
