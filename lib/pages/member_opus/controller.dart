import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/grpc/bilibili/app/dynamic/v2.pb.dart'
    show OpusSpaceFlowResp, OpusFlowItem, SectionOpusCollection;
import 'package:pilinarafuture/grpc/space.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/space/space/tab2.dart';
import 'package:pilinarafuture/presentation/page_model.dart';
import 'package:pilinarafuture/state/signals.dart';

class MemberOpusController
    extends ListPageModel<OpusSpaceFlowResp, OpusFlowItem> {
  MemberOpusController({required this.mid});

  final int mid;

  String? next;
  Signal<SpaceTabFilter> type = signal(
    SpaceTabFilter(
      text: tr('pages.member_opus.controller.text_dc0e57cb'),
      meta: "all",
      tabName: "图文",
    ),
  );
  SectionOpusCollection? collection;

  @override
  void initialize() {
    super.initialize();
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
}
