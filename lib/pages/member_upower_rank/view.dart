import 'package:material_ui/material_ui.dart' hide ListTile;
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/flutter/list_tile.dart';
import 'package:pilinarafuture/common/widgets/flutter/refresh_indicator.dart';
import 'package:pilinarafuture/common/widgets/keep_alive_wrapper.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/loading_widget.dart';
import 'package:pilinarafuture/common/widgets/pendant_avatar.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/scroll_physics.dart'
    show tabBarView;
import 'package:pilinarafuture/design/motion/tabs.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/upower_rank/rank_info.dart';
import 'package:pilinarafuture/pages/member_upower_rank/controller.dart';
import 'package:pilinarafuture/presentation/load_view.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/routes/_session/members.dart';
import 'package:pilinarafuture/routes/_session/upower-rank/input.dart';
import 'package:pilinarafuture/runtime/tab_children.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/utils/extension/scroll_controller_ext.dart';
import 'package:pilinarafuture/utils/extension/widget_ext.dart';

class UpowerRankPage extends StatefulWidget {
  final TabChildren<int?, ScrollController>? links;
  final MemberRanking input;

  const UpowerRankPage({
    required this.input,
    super.key,
    this.links,
    this.privilegeType,
  });

  final int? privilegeType;

  @override
  State<UpowerRankPage> createState() => _UpowerRankPageState();

  static Future<void>? toUpowerRank({
    required Object mid,
    required String name,
    required Object? count,
  }) {
    return nav.push(upowerRankTarget((mid: mid, name: name, count: count)));
  }
}

class _UpowerRankPageState extends State<UpowerRankPage>
    with AutomaticKeepAliveClientMixin, ModelOwner {
  final _tabs = TabChildren<int?, ScrollController>();
  String get _name => widget.input.name;
  Object? get _count => widget.input.count;
  String get _upMid => widget.input.mid.toString();
  late final UpowerRankController _controller;

  @override
  void initState() {
    super.initState();
    _controller = own(
      UpowerRankController(privilegeType: widget.privilegeType, upMid: _upMid),
    );
    if (widget.links case final links?) {
      onDispose(
        links.attach(widget.privilegeType, _controller.scrollController),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    final padding = MediaQuery.viewPaddingOf(context);
    final child = refreshIndicator(
      onRefresh: _controller.onRefresh,
      child: CustomScrollView(
        controller: _controller.scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: EdgeInsets.only(bottom: padding.bottom + 100),
            sliver: LoadView.sliver(
              source: _controller.loadingState,
              builder: (_, state) => _buildBody(theme, state),
            ),
          ),
        ],
      ),
    );
    if (widget.privilegeType == null) {
      return SimpleScaffold(
        appBar: AppBar(
          title: Text(
            tr('pages.member_upower_rank.view.text_163f3ef2', [
              _name,
              _count == null ? '' : '($_count)',
            ]),
          ),
          actions: [
            TextButton(
              onPressed: () => nav.open(
                RouteId.webview,
                parameters: {
                  'url':
                      'https://member.bilibili.com/mall/upower-pay?mid=$_upMid&oid=$_upMid',
                },
              ),
              style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
              child: Text(tr('pages.member_upower_rank.view.text_a5e408ea')),
            ),
            const SizedBox(width: 12),
          ],
        ),
        body: Padding(
          padding: EdgeInsets.only(left: padding.left, right: padding.right),
          child: SignalBuilder(
            builder: (_) {
              final tabs = _controller.tabs.value;
              return tabs != null
                  ? AppTabs(
                      length: tabs.length,
                      child: Builder(
                        builder: (context) {
                          return Column(
                            children: [
                              TabBar(
                                isScrollable: true,
                                tabAlignment: TabAlignment.start,
                                tabs: tabs
                                    .map(
                                      (e) => Tab(
                                        text:
                                            '${e.name!}(${e.memberTotal ?? 0})',
                                      ),
                                    )
                                    .toList(),
                                onTap: (index) {
                                  if (!DefaultTabController.of(context)
                                      .indexIsChanging) {
                                    (index == 0
                                            ? _controller.scrollController
                                            : _tabs[tabs[index].privilegeType])
                                        ?.animToTop();
                                  }
                                },
                              ),
                              Expanded(
                                child: tabBarView(
                                  children: [
                                    KeepAliveWrapper(child: child),
                                    ...tabs
                                        .skip(1)
                                        .map(
                                          (e) => UpowerRankPage(
                                            input: widget.input,
                                            privilegeType: e.privilegeType,
                                            links: _tabs,
                                          ),
                                        ),
                                  ],
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    )
                  : child;
            },
          ),
        ).constraintWidth(),
      );
    } else {
      return child;
    }
  }

  Widget _buildBody(
    ThemeData theme,
    LoadingState<List<UpowerRankInfo>?> loadingState,
  ) {
    late final width = MediaQuery.textScalerOf(context).scale(32);
    return switch (loadingState) {
      Loading() => const SliverFillRemaining(child: m3eLoading),
      Success<List<UpowerRankInfo>?>(:final response) =>
        response != null && response.isNotEmpty
            ? SliverList.builder(
                itemCount: response.length,
                itemBuilder: (context, index) {
                  if (index == response.length - 1) {
                    _controller.onLoadMore();
                  }
                  final item = response[index];
                  return Material(
                    type: MaterialType.transparency,
                    child: ListTile(
                      onTap: () => nav.space(item.mid),
                      leading: SizedBox(
                        width: width,
                        child: Center(
                          child: Text(
                            (index + 1).toString(),
                            style: TextStyle(
                              fontSize: 16,
                              fontStyle: FontStyle.italic,
                              fontWeight: FontWeight.bold,
                              color: switch (index) {
                                0 => const Color(0xFFfdad13),
                                1 => const Color(0xFF8aace1),
                                2 => const Color(0xFFdfa777),
                                _ => theme.colorScheme.outline,
                              },
                            ),
                          ),
                        ),
                      ),
                      title: Row(
                        spacing: 12,
                        children: [
                          PendantAvatar(
                            item.avatar,
                            size: 38,
                            mid: item.mid,
                          ),
                          Text(
                            item.nickname!,
                            style: const TextStyle(fontSize: 14),
                          ),
                        ],
                      ),
                      trailing: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: item.day!.toString(),
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            TextSpan(
                              text: tr(
                                'pages.member_upower_rank.view.text_4ce3054e',
                              ),
                              style: const TextStyle(fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              )
            : HttpError(onReload: _controller.onReload),
      Failure(:final errMsg) => HttpError(
        errMsg: errMsg,
        onReload: _controller.onReload,
      ),
    };
  }

  @override
  bool get wantKeepAlive => widget.privilegeType != null;
}
