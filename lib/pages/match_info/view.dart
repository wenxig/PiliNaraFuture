import 'package:fixnum/fixnum.dart' show Int64;
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/flutter/refresh_indicator.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/view_safe_area.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/replies/domain/share.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show ReplyInfo;
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/match/match_info/contest.dart';
import 'package:pilinarafuture/pages/common/dyn/common_dyn_page.dart';
import 'package:pilinarafuture/pages/match_info/controller.dart';
import 'package:pilinarafuture/pages/match_info/widgets/match_info_item.dart';
import 'package:pilinarafuture/pages/video/reply_reply/view.dart';
import 'package:pilinarafuture/utils/extension/get_ext.dart';
import 'package:pilinarafuture/utils/extension/widget_ext.dart';

class MatchInfoPage extends StatefulWidget {
  const MatchInfoPage({super.key, required this.id});
  final String id;

  @override
  State<MatchInfoPage> createState() => _MatchInfoPageState();
}

class _MatchInfoPageState extends CommonDynPageState<MatchInfoPage> {
  @override
  late final MatchInfoController controller = Get.putOrFind(
    () => MatchInfoController(widget.id),
    tag: widget.id,
  );

  @override
  ReplyShare shareReply() => const ReplyShare();

  @override
  Widget build(BuildContext context) {
    return fabAnimWrapper(
      child: SimpleScaffold(
        appBar: AppBar(title: Text(tr('pages.match_info.view.text_43ae9953'))),
        body: ViewSafeArea(
          child: refreshIndicator(
            onRefresh: controller.onRefresh,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SignalBuilder(
                  builder: (_) => _buildInfo(controller.infoState.value),
                ),
                buildReplyHeader(),
                SignalBuilder(
                  builder: (_) => replyList(controller.loadingState.value),
                ),
              ],
            ),
          ),
        ).constraintWidth(),
        fab: SlideTransition(position: fabAnimation, child: fabButton),
      ),
    );
  }

  Widget _buildInfo(LoadingState<MatchContest?> infoState) {
    if (infoState case Success(:final response?)) {
      try {
        return SliverToBoxAdapter(
          child: Padding(
            padding: const .symmetric(vertical: 10),
            child: MatchInfoItem(contest: response),
          ),
        );
      } catch (_) {
        return const SliverToBoxAdapter();
      }
    }
    return const SliverToBoxAdapter();
  }

  @override
  void replyReply(BuildContext context, ReplyInfo replyItem, Int64? id) {
    Get.to(
      SimpleScaffold(
        appBar: AppBar(
          title: Text(tr('pages.match_info.view.text_f7b44156')),
          shape: Border(
            bottom: BorderSide(
              color: theme.colorScheme.outline.withValues(alpha: 0.1),
            ),
          ),
        ),
        body: ViewSafeArea(
          child: VideoReplyReplyPanel(
            enableSlide: false,
            id: id,
            oid: replyItem.oid.toInt(),
            rpid: replyItem.id,
            isVideoDetail: false,
            replyType: controller.replyType,
            firstFloor: replyItem,
            share: shareReply,
          ),
        ).constraintWidth(),
      ),
    );
  }
}
