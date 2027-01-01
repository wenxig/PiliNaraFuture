import 'package:fixnum/fixnum.dart' show Int64;
import 'package:material_ui/material_ui.dart';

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
import 'package:pilinarafuture/presentation/load_view.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/routes/_session/reply-thread/input.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/utils/extension/widget_ext.dart';

class MatchInfoPage extends StatefulWidget {
  const MatchInfoPage({super.key, required this.id});
  final String id;

  @override
  State<MatchInfoPage> createState() => _MatchInfoPageState();
}

class _MatchInfoPageState extends CommonDynPageState<MatchInfoPage>
    with ModelOwner {
  @override
  late final MatchInfoController controller = own(
    MatchInfoController(widget.id),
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
                LoadView.sliver(
                  source: controller.infoState,
                  builder: (_, state) => _buildInfo(state),
                ),
                buildReplyHeader(),
                LoadView.sliver(
                  source: controller.loadingState,
                  builder: (_, state) => replyList(state),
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
  Future<void>? showThread(
    BuildContext context,
    ReplyInfo replyItem,
    Int64? id,
  ) {
    return nav.push(
      threadTarget(
        ThreadInput.from(
          replyItem,
          type: controller.replyType,
          rpId: id,
          share: shareReply,
        ),
      ),
    );
  }
}
