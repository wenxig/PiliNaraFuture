import 'package:easy_debounce/easy_throttle.dart';
import 'package:fixnum/fixnum.dart' show Int64;
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/skeleton/video_reply.dart';
import 'package:pilinarafuture/common/sliver_single_child_delegate.dart';
import 'package:pilinarafuture/common/style.dart';
import 'package:pilinarafuture/common/widgets/custom_icon.dart';
import 'package:pilinarafuture/common/widgets/filtered_replies.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/common/widgets/scaffold/mini_scaffold.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/sliver/sliver_pinned_header.dart';
import 'package:pilinarafuture/common/widgets/view_safe_area.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/replies/domain/share.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show ReplyInfo, MainListReply;
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/enum_with_label.dart';
import 'package:pilinarafuture/pages/article/widgets/sliver_list.dart';
import 'package:pilinarafuture/pages/common/dyn/common_dyn_controller.dart';
import 'package:pilinarafuture/pages/common/fab_mixin.dart';
import 'package:pilinarafuture/pages/common/reply/reply_footer_mixin.dart';
import 'package:pilinarafuture/pages/common/reply/vote/reply_vote_item.dart';
import 'package:pilinarafuture/pages/video/reply/widgets/reply_item_grpc.dart';
import 'package:pilinarafuture/pages/video/reply_reply/view.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/utils/extension/num_ext.dart';
import 'package:pilinarafuture/utils/extension/size_ext.dart';
import 'package:pilinarafuture/utils/feed_back.dart';
import 'package:pilinarafuture/utils/num_utils.dart';

enum DynType implements EnumWithLabel {
  repost('dynamic.tab.repost'),
  reply('dynamic.tab.reply'),
  like('dynamic.tab.like');

  final String _localeKey;

  @override
  String get label => tr(_localeKey);
  const DynType(this._localeKey);
}

mixin DynReplyLocateStateMixin<T extends StatefulWidget>
    on CommonDynPageMixin<T> {
  DynReplyLocateMixin get dynReplyLocateCtr =>
      controller as DynReplyLocateMixin;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    dynReplyLocateCtr.didChangeDependencies(context);
  }

  @override
  Widget buildReply(BuildContext context, int index, ReplyInfo item) {
    final child = super.buildReply(context, index, item);
    final controller = dynReplyLocateCtr;
    if (item.id == controller.targetRootRpId) {
      final targetSecondRpId = controller.targetSecondRpId;
      if (targetSecondRpId == null) {
        return controller.colorAnimWrapper(theme.colorScheme, child);
      } else {
        controller
          ..targetRootRpId = null
          ..targetSecondRpId = null;
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => replyReply(context, item, targetSecondRpId),
        );
      }
    }
    return child;
  }
}

abstract class CommonDynPageState<T extends StatefulWidget> extends State<T>
    with
        SingleTickerProviderStateMixin<T>,
        BaseFabMixin,
        FabMixin,
        ReplyFooterMixin<T, MainListReply>,
        CommonDynPageMixin<T> {}

abstract class CommonDynPageMultiState<T extends StatefulWidget>
    extends State<T>
    with
        TickerProviderStateMixin<T>,
        BaseFabMixin,
        FabMixin,
        ReplyFooterMixin<T, MainListReply>,
        CommonDynPageMixin<T> {
  late final TabController tabController;

  @override
  void initState() {
    super.initState();
    tabController = TabController(
      length: DynType.values.length,
      initialIndex: DynType.reply.index,
      vsync: this,
    );
  }

  @override
  void dispose() {
    tabController.dispose();
    super.dispose();
  }
}

mixin CommonDynPageMixin<T extends StatefulWidget>
    on
        State<T>,
        TickerProvider,
        BaseFabMixin<T>,
        FabMixin<T>,
        ReplyFooterMixin<T, MainListReply> {
  @override
  CommonDynController get controller;
  bool get isArticle => false;

  bool get horizontalPreview => !isPortrait && controller.horizontalPreview;

  ReplyShare shareReply();

  late ThemeData theme;
  @override
  ColorScheme get colorScheme => theme.colorScheme;
  late bool isPortrait;
  late double maxWidth;
  late double maxHeight;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final size = MediaQuery.sizeOf(context);
    theme = Theme.of(context);
    maxWidth = size.width;
    maxHeight = size.height;
    isPortrait = size.isPortrait;
  }

  @override
  bool onNotification(UserScrollNotification notification) {
    if (notification.metrics.axisDirection == .down) {
      return super.onNotification(notification);
    }
    return false;
  }

  Widget buildReplyHeader() {
    final secondary = theme.colorScheme.secondary;
    return SliverPinnedHeader(
      backgroundColor: theme.colorScheme.surface,
      child: Padding(
        padding: const .fromLTRB(12, 2.5, 6, 2.5),
        child: Row(
          mainAxisAlignment: .spaceBetween,
          children: [
            SignalBuilder(
              builder: (_) {
                final count = controller.count.value;
                return Text(
                  tr('pages.common.dyn.common_dyn_page.text_2a6e3f08', [
                    count == -1 ? 0 : NumUtils.numFormat(count),
                  ]),
                );
              },
            ),
            TextButton.icon(
              style: Style.buttonStyle,
              onPressed: controller.queryBySort,
              icon: Icon(Icons.sort, size: 16, color: secondary),
              label: SignalBuilder(
                builder: (_) => Text(
                  controller.sortType.value.descShort,
                  style: TextStyle(fontSize: 13, color: secondary),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget replyList(LoadingState<List<ReplyInfo>?> loadingState) {
    switch (loadingState) {
      case Loading():
        return const SliverPrototypeExtentList(
          prototypeItem: VideoReplySkeleton(),
          delegate: SliverSingleChildDelegate(
            count: 12,
            child: VideoReplySkeleton(),
          ),
        );
      case Success(:final response):
        if (response != null && response.isNotEmpty) {
          var count = response.length + 1;
          final voteCard = controller.voteCard;
          final hasVote = voteCard != null;
          if (hasVote) {
            count++;
          }
          return ArticleSliverList.builder(
            itemCount: count,
            isArticle: isArticle,
            itemBuilder: (context, index) {
              if (hasVote) {
                if (index == 0) {
                  return buildVoteCard(context, theme.colorScheme, voteCard);
                } else {
                  index--;
                }
              }
              if (index == response.length) {
                return buildFooter();
              } else {
                return buildReply(context, index, response[index]);
              }
            },
          );
        }

        final child = httpError(
          errMsg: tr('pages.common.dyn.common_dyn_page.errmsg_42784f50'),
          onReload: controller.onReload,
        );
        if (controller.voteCard case final voteCard?) {
          return SliverMainAxisGroup(
            slivers: [
              SliverToBoxAdapter(
                child: buildVoteCard(context, theme.colorScheme, voteCard),
              ),
              child,
            ],
          );
        }
        return child;
      case Failure(:final errMsg):
        return httpError(errMsg: errMsg, onReload: controller.onReload);
    }
  }

  Widget buildReply(BuildContext context, int index, ReplyInfo item) {
    return ReplyItemGrpc(
      replyItem: item,
      replyLevel: 1,
      replyReply: (item, id) => throttleReplyReply(context, item, id),
      onReply: (item) => controller.onReply(context, item),
      share: shareReply,
      onDelete: (item, subIndex) => controller.onRemove(index, item, subIndex),
      upMid: controller.upMid,
      onViewImage: hideFab,
      onCheckReply: controller.onCheckReply,
      onToggleTop: (item) => controller.onToggleTop(
        item,
        index,
        controller.oid,
        controller.replyType,
      ),
    );
  }

  Widget httpError({String? errMsg, VoidCallback? onReload}) {
    return HttpError(errMsg: errMsg, onReload: controller.onReload);
  }

  void throttleReplyReply(BuildContext context, ReplyInfo replyItem, int? id) {
    EasyThrottle.throttle(
      'replyReply',
      const Duration(milliseconds: 500),
      () => replyReply(context, replyItem, id == null ? null : Int64(id)),
    );
  }

  void replyReply(BuildContext context, ReplyInfo replyItem, Int64? id) {
    Widget replyReplyPage({bool showBackBtn = true}) {
      final child = ViewSafeArea(
        left: showBackBtn,
        right: showBackBtn,
        child: VideoReplyReplyPanel(
          enableSlide: false,
          id: id,
          oid: replyItem.oid.toInt(),
          rpid: replyItem.id,
          isVideoDetail: !showBackBtn,
          replyType: controller.replyType,
          firstFloor: replyItem,
          share: shareReply,
          upMid: controller.upMid,
        ),
      );
      if (showBackBtn) {
        return SimpleScaffold(
          appBar: AppBar(
            title: Text(tr('pages.common.dyn.common_dyn_page.text_f7b44156')),
            shape: Border(
              bottom: BorderSide(
                color: theme.colorScheme.outline.withValues(alpha: 0.1),
              ),
            ),
          ),
          body: child,
        );
      }
      return child;
    }

    if (!isPortrait) {
      final scaffoldState = MiniScaffold.maybeOf(context);
      if (scaffoldState != null) {
        hideFab();
        scaffoldState.showBottomSheet(
          constraints: const BoxConstraints(),
          (context) => replyReplyPage(showBackBtn: false),
        );
        return;
      }
    }

    Get.to(
      replyReplyPage,
      routeName: 'dynamicDetail-Copy',
    );
  }

  Widget ratioWidget(double maxWidth) => IconButton(
    tooltip: tr('pages.common.dyn.common_dyn_page.tooltip_59a9e969'),
    onPressed: () => showDialog(
      context: context,
      builder: (context) => Align(
        alignment: Alignment.topRight,
        child: Container(
          margin: const EdgeInsets.only(top: 56, right: 16),
          width: maxWidth / 4,
          height: 32,
          child: Builder(
            builder: (context) => Slider(
              min: 1,
              max: 100,
              value: controller.ratio.first,
              onChanged: (value) {
                if (value >= 10 && value <= 90) {
                  value = value.toPrecision(2);
                  controller.ratio
                    ..[0] = value
                    ..[1] = 100 - value;

                  (context as Element).markNeedsBuild();
                  setState(() {});
                }
              },
              onChangeEnd: (_) =>
                  prefs.write(K.dynamicDetailRatio.to(controller.ratio)),
            ),
          ),
        ),
      ),
    ),
    icon: const Icon(CustomIcons.splitscreen_rotate_90, size: 19),
  );

  FloatingActionButtonLocation get floatingActionButtonLocation =>
      controller.showDynActionBar
      ? const ActionBarLocation()
      : const NoBottomPaddingFabLocation();

  Widget get fabButton => Padding(
    padding: .only(
      right: kFloatingActionButtonMargin + padding.right,
      bottom: kFloatingActionButtonMargin + padding.bottom,
    ),
    child: replyButton,
  );

  Widget get replyButton => Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 8,
    children: [
      FilteredRepliesButton(
        oid: '${controller.oid}',
        replyType: controller.replyType,
      ),
      FloatingActionButton(
        heroTag: null,
        onPressed: () {
          try {
            feedBack();
            controller.onReply(
              context,
              null,
              oid: controller.oid,
              replyType: controller.replyType,
              mentionItem: controller.mentionItem,
            );
          } catch (_) {}
        },
        tooltip: tr('pages.common.dyn.common_dyn_page.tooltip_6849b825'),
        child: const Icon(Icons.reply),
      ),
    ],
  );
}
