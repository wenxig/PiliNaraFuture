import 'package:material_ui/material_ui.dart' hide ListTile;

import 'package:pilinarafuture/common/widgets/flutter/list_tile.dart';
import 'package:pilinarafuture/common/widgets/flutter/refresh_indicator.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/loading_widget.dart';
import 'package:pilinarafuture/common/widgets/pendant_avatar.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/view_sliver_safe_area.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/member_guard/guard_top_list.dart';
import 'package:pilinarafuture/pages/member_guard/controller.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/presentation/load_view.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/routes/_session/member-guard/input.dart';
import 'package:pilinarafuture/routes/_session/members.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/utils/bili_utils.dart';
import 'package:pilinarafuture/utils/extension/widget_ext.dart';

class MemberGuard extends StatefulWidget {
  final MemberRanking input;

  const MemberGuard({required this.input, super.key});

  @override
  State<MemberGuard> createState() => _MemberGuardState();

  static Future<void>? toMemberGuard({
    required Object mid,
    required String name,
    required Object? count,
  }) {
    return nav.push(memberGuardTarget((mid: mid, name: name, count: count)));
  }
}

class _MemberGuardState extends State<MemberGuard> with ModelOwner {
  String get _userName => widget.input.name;
  Object? get _count => widget.input.count;
  late final MemberGuardController _controller;

  @override
  void initState() {
    super.initState();
    _controller = own(MemberGuardController(widget.input.mid));
  }

  @override
  Widget build(BuildContext context) {
    return SimpleScaffold(
      appBar: AppBar(
        title: Text(
          tr('pages.member_guard.view.text_ec089105', [
            _userName,
            _count == null ? '' : '($_count)',
          ]),
        ),
      ),
      body: refreshIndicator(
        onRefresh: _controller.onRefresh,
        child: CustomScrollView(
          slivers: [
            ViewSliverSafeArea(
              sliver: LoadView.sliver(
                source: _controller.loadingState,
                builder: (_, state) => _buildBody(state),
              ),
            ),
          ],
        ),
      ).constraintWidth(),
    );
  }

  Widget _buildBody(LoadingState<List<GuardItem>?> state) {
    switch (state) {
      case Loading():
        return linearLoading;
      case Success<List<GuardItem>?>(:final response):
        return SliverMainAxisGroup(
          slivers: [
            _buildTopItems(),
            if (response!.isNotEmpty)
              SliverPadding(
                padding: const .only(top: 10),
                sliver: SliverList.separated(
                  itemCount: response.length,
                  itemBuilder: (context, index) {
                    if (index == response.length - 1) {
                      _controller.onLoadMore();
                    }

                    final item = response[index];
                    return ListTile(
                      safeArea: false,
                      visualDensity: .comfortable,
                      onTap: () => nav.space(item.uid),
                      leading: _avatar(
                        item.uid,
                        item.face,
                        32,
                        item.guardLevel,
                      ),
                      title: Text(
                        item.username,
                        style: const TextStyle(fontSize: 14),
                      ),
                    );
                  },
                  separatorBuilder: (_, _) => const SizedBox(height: 4),
                ),
              ),
          ],
        );
      case Failure(:final errMsg):
        return HttpError(errMsg: errMsg, onReload: _controller.onReload);
    }
  }

  Widget _buildTopItem(GuardItem item, double size) {
    final child = PressTarget(
      behavior: .opaque,
      onTap: () => nav.space(item.uid),
      child: Padding(
        padding: const .symmetric(vertical: 10.0),
        child: Column(
          spacing: 5,
          mainAxisSize: .min,
          children: [
            SizedBox(
              height: 67.5, // 50 * 1.35
              child: Align(
                alignment: .bottomCenter,
                child: _avatar(item.uid, item.face, size, item.guardLevel),
              ),
            ),
            Text(item.username, maxLines: 1, overflow: .ellipsis),
          ],
        ),
      ),
    );
    if (PlatformUtils.isDesktop) {
      return MouseRegion(cursor: SystemMouseCursors.click, child: child);
    }
    return child;
  }

  Widget _buildTopItems() {
    final Widget first;
    final Widget second;
    final Widget third;
    if (_controller.tops.firstOrNull case final item?) {
      first = _buildTopItem(item, 50);
    } else {
      first = const SizedBox.shrink();
    }
    if (_controller.tops.elementAtOrNull(1) case final item?) {
      second = _buildTopItem(item, 42);
    } else {
      second = const SizedBox.shrink();
    }
    if (_controller.tops.elementAtOrNull(2) case final item?) {
      third = _buildTopItem(item, 42);
    } else {
      third = const SizedBox.shrink();
    }
    return SliverToBoxAdapter(
      child: Row(
        children: [
          Expanded(child: second),
          Expanded(child: first),
          Expanded(child: third),
        ],
      ),
    );
  }

  static Widget _avatar(Object? mid, String url, double size, int guardLevel) {
    return SizedBox.square(
      dimension: size * 1.35,
      child: Center(
        child: PendantAvatar(
          url,
          size: size,
          mid: mid,
          guardFrame: BiliUtils.liveGuardPendant(guardLevel),
        ),
      ),
    );
  }
}
