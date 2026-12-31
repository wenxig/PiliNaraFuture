import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:get/get.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/grpc/bilibili/app/dynamic/v2.pb.dart'
    show OpusSpaceFlowResp, OpusFlowItem, SectionOpusCollection;
import 'package:pilinarafuture/grpc/space.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/space/space/tab2.dart';
import 'package:pilinarafuture/pages/common/common_list_controller.dart';
import 'package:pilinarafuture/pages/member/controller.dart';
import 'package:pilinarafuture/state/signals.dart';

class MemberOpusController
    extends CommonListController<OpusSpaceFlowResp, OpusFlowItem> {
  MemberOpusController({required this.heroTag, required this.mid});

  final String? heroTag;
  final int mid;

  String? next;
  Signal<SpaceTabFilter> type = signal(
    SpaceTabFilter(
      text: tr('pages.member_opus.controller.text_dc0e57cb'),
      meta: "all",
      tabName: "图文",
    ),
  );
  List<SpaceTabFilter>? filter;
  SectionOpusCollection? collection;

  @override
  void onInit() {
    super.onInit();
    filter = Get.find<MemberController>(tag: heroTag).tab2
        ?.firstWhereOrNull((e) => e.param == 'contribute')
        ?.items
        ?.firstWhereOrNull((e) => e.param == 'opus')
        ?.filter;
    queryData();
  }

  @override
  Future<void> onRefresh() {
    next = null;
    collection = null;
    return super.onRefresh();
  }

  @override
  List<OpusFlowItem>? getDataList(OpusSpaceFlowResp response) {
    final next = response.nextPage.next;
    if (next.isNotEmpty) {
      this.next = next;
    } else {
      isEnd = true;
    }
    return response.itemList;
  }

  @override
  bool customHandleResponse(
    bool isRefresh,
    Success<OpusSpaceFlowResp> response,
  ) {
    if (isRefresh && response.response.hasHostUpOpusCollection()) {
      collection = response.response.hostUpOpusCollection;
    }
    return super.customHandleResponse(isRefresh, response);
  }

  @override
  Future<LoadingState<OpusSpaceFlowResp>> customGetData() =>
      SpaceGrpc.opusSpaceFlow(
        hostMid: mid,
        next: next,
        filterType: type.value.meta,
      );

  void onCollapseCollection() {
    try {
      final outerController = Get.find<MemberController>(tag: heroTag)
          .scrollKey
          .currentState!
          .outerController;
      outerController.jumpTo(outerController.offset);
    } catch (_) {
      if (kDebugMode) rethrow;
    }
  }
}
