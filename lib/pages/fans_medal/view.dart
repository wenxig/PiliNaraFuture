import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/flutter/refresh_indicator.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/loading_widget.dart';
import 'package:pilinarafuture/common/widgets/view_sliver_safe_area.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/design/theme/colors.dart';
import 'package:pilinarafuture/design/theme/context.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/live/presentation/medal_settings.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/live/live_fans_medal/item.dart';
import 'package:pilinarafuture/pages/fans_medal/controller.dart';
import 'package:pilinarafuture/pages/member/widget/medal_widget.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/utils/num_utils.dart';

const _kMedalAlign = Alignment(-0.7, 0);
const _kBtnBorderRadius = BorderRadius.all(.circular(4));
const _kBtnPadding = EdgeInsets.symmetric(horizontal: 3, vertical: 2);

class FansMedalPage extends StatefulWidget {
  const FansMedalPage({super.key});

  @override
  State<FansMedalPage> createState() => _FansMedalPageState();
}

class _FansMedalPageState extends State<FansMedalPage> with ModelOwner {
  late final _controller = own(FansMedalController());
  late ColorScheme colorScheme;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    colorScheme = .of(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: SignalBuilder(
          builder: (_) {
            final count = _controller.count.value;
            return Text(
              tr('pages.fans_medal.view.text_4648f6ee', [
                count != null ? '($count)' : '',
              ]),
            );
          },
        ),
        actions: [
          IconButton(
            tooltip: tr('pages.fans_medal.view.tooltip_7ce72c08'),
            onPressed: () => showMedalSettings(context),
            icon: const Icon(Icons.settings),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: refreshIndicator(
        onRefresh: _controller.onRefresh,
        child: CustomScrollView(
          slivers: [
            ViewSliverSafeArea(
              sliver: SignalBuilder(
                builder: (_) => _buildBody(_controller.loadingState.value),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(LoadingState<List<FansMedalItem>?> state) {
    return switch (state) {
      Loading() => linearLoading,
      Success(:final response) =>
        response != null && response.isNotEmpty
            ? SliverList.builder(
                itemCount: response.length + 1,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return _header();
                  }

                  if (index == response.length) {
                    _controller.onLoadMore();
                  }

                  final item = response[index - 1];
                  return _buildItem(index, item);
                },
              )
            : HttpError(onReload: _controller.onReload),
      Failure(:final errMsg) => HttpError(
        errMsg: errMsg,
        onReload: _controller.onReload,
      ),
    };
  }

  Widget _buildItem(int index, FansMedalItem item) {
    final medal = item.medal;
    final isWearing = medal.wearingStatus == 1;
    final medalWidget = MedalWidget.fromMedalInfo(
      medal: item.uinfoMedal,
      padding: const .symmetric(horizontal: 6, vertical: 4),
    );
    const strutStyle = StrutStyle(leading: 0, height: 1, fontSize: 12);
    final child = Padding(
      padding: const .symmetric(horizontal: 12),
      child: Row(
        children: [
          Expanded(
            flex: 5,
            child: Align(alignment: _kMedalAlign, child: medalWidget),
          ),
          Expanded(
            flex: 6,
            child: PressTarget(
              behavior: .translucent,
              onTap: () => nav.space(item.uinfoMedal.ruid),
              child: Padding(
                padding: const .symmetric(vertical: 12),
                child: Text(
                  item.anchorInfo.nickName,
                  maxLines: 1,
                  overflow: .ellipsis,
                  style: const TextStyle(fontSize: 13),
                ),
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              '${medal.intimacy}/${NumUtils.numFormat(medal.nextIntimacy)}',
              style: TextStyle(fontSize: 13, color: colorScheme.outline),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              '${medal.todayFeed}/${NumUtils.numFormat(medal.dayLimit)}',
              style: TextStyle(fontSize: 13, color: colorScheme.outline),
            ),
          ),
          Expanded(
            flex: 5,
            child: isWearing
                ? Align(
                    alignment: .centerLeft,
                    child: PressTarget(
                      onTap: () => _controller.toggle(item),
                      behavior: .translucent,
                      child: Container(
                        padding: _kBtnPadding,
                        decoration: BoxDecoration(
                          borderRadius: _kBtnBorderRadius,
                          border: .all(
                            color: BiliColors.linkBlue.withValues(alpha: 0.6),
                          ),
                        ),
                        child: Text(
                          tr('pages.fans_medal.view.text_99bd7e7d'),
                          style: const TextStyle(
                            height: 1,
                            fontSize: 12,
                            color: BiliColors.linkBlue,
                          ),
                          strutStyle: strutStyle,
                        ),
                      ),
                    ),
                  )
                : Row(
                    spacing: 8,
                    mainAxisSize: .min,
                    children: [
                      PressTarget(
                        onTap: () => _controller.toggle(item),
                        behavior: .translucent,
                        child: Container(
                          padding: _kBtnPadding,
                          decoration: BoxDecoration(
                            borderRadius: _kBtnBorderRadius,
                            border: .all(
                              color: BiliColors.linkPurple.withValues(
                                alpha: 0.6,
                              ),
                            ),
                          ),
                          child: Text(
                            tr('pages.fans_medal.view.text_b908432b'),
                            style: const TextStyle(
                              height: 1,
                              fontSize: 12,
                              color: BiliColors.linkPurple,
                            ),
                            strutStyle: strutStyle,
                          ),
                        ),
                      ),
                      PressTarget(
                        onTap: () => _onDel(item, medalWidget),
                        behavior: .translucent,
                        child: Container(
                          padding: _kBtnPadding,
                          decoration: BoxDecoration(
                            borderRadius: _kBtnBorderRadius,
                            border: .all(
                              color: BiliColors.linkOrange.withValues(
                                alpha: 0.6,
                              ),
                            ),
                          ),
                          child: Text(
                            tr('pages.fans_medal.view.text_2f9daa82'),
                            style: const TextStyle(
                              height: 1,
                              fontSize: 12,
                              color: BiliColors.linkOrange,
                            ),
                            strutStyle: strutStyle,
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
    if (index.isOdd) {
      return ColoredBox(
        color: colorScheme.isDark
            ? colorScheme.surfaceContainerHigh
            : colorScheme.surfaceContainer,
        child: child,
      );
    }
    return child;
  }

  Widget _header() {
    return DefaultTextStyle(
      style: TextStyle(fontSize: 13, color: colorScheme.onSurfaceVariant),
      child: Padding(
        padding: const .fromLTRB(12, 0, 12, 10),
        child: Row(
          children: [
            Expanded(
              flex: 5,
              child: Align(
                alignment: _kMedalAlign,
                child: Text(tr('pages.fans_medal.view.text_09afe990')),
              ),
            ),
            Expanded(
              flex: 6,
              child: Text(tr('pages.fans_medal.view.text_aab54978')),
            ),
            Expanded(
              flex: 3,
              child: Text(tr('pages.fans_medal.view.text_23585a20')),
            ),
            Expanded(
              flex: 3,
              child: Text(tr('pages.fans_medal.view.text_614b4305')),
            ),
            Expanded(
              flex: 5,
              child: Text(tr('pages.fans_medal.view.text_ed31fbb4')),
            ),
          ],
        ),
      ),
    );
  }

  void _onDel(FansMedalItem item, MedalWidget medalWidget) {
    bool checked = false;
    showAppDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) {
          final colorScheme = ColorScheme.of(context);
          final descStyle = TextStyle(
            fontSize: 13,
            color: colorScheme.onSurfaceVariant,
          );
          final color = checked ? colorScheme.primary : colorScheme.outline;
          return AlertDialog(
            scrollable: true,
            title: Text(tr('pages.fans_medal.view.text_03b507ab')),
            content: Column(
              spacing: 10,
              mainAxisSize: .min,
              crossAxisAlignment: .start,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      tr('pages.fans_medal.view.text_d2fbc84c'),
                      style: descStyle,
                    ),
                    medalWidget,
                    const SizedBox(width: 12),
                    Text(
                      tr('pages.fans_medal.view.text_34d5c1e2'),
                      style: descStyle,
                    ),
                    Text(
                      item.anchorInfo.nickName,
                      style: const TextStyle(fontWeight: .bold),
                    ),
                  ],
                ),
                Text(
                  tr('pages.fans_medal.view.text_aa138c8e'),
                  style: descStyle,
                ),
                PressTarget(
                  behavior: .translucent,
                  onTap: () {
                    update(() => checked = !checked);
                  },
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 4,
                    children: [
                      Icon(
                        size: 20,
                        color: color,
                        checked
                            ? Icons.check_box
                            : Icons.check_box_outline_blank,
                      ),
                      Text(
                        tr('pages.fans_medal.view.text_2fd7bd21'),
                        style: TextStyle(color: color),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => finishRoute(context),
                child: Text(
                  tr('pages.fans_medal.view.text_2cd0f3be'),
                  style: TextStyle(color: colorScheme.outline),
                ),
              ),
              TextButton(
                onPressed: checked
                    ? () {
                        if (finishRoute(context)) _showDelSnackbar(item);
                      }
                    : null,
                child: Text(tr('pages.fans_medal.view.text_a3ea3c17')),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showDelSnackbar(FansMedalItem item) {
    bool cancelled = false;
    final state = ScaffoldMessenger.of(context);
    final ctr = state.showSnackBar(
      SnackBar(
        persist: false,
        showCloseIcon: true,
        content: Text(tr('pages.fans_medal.view.text_f5c342dc')),
        backgroundColor: colorScheme.onInverseSurface,
        action: SnackBarAction(
          label: tr('pages.fans_medal.view.label_a6926595'),
          textColor: colorScheme.onSecondaryContainer,
          backgroundColor: colorScheme.secondaryContainer,
          onPressed: () {
            cancelled = true;
            state.hideCurrentSnackBar();
          },
        ),
      ),
    );
    ctr.completer.future.whenComplete(() {
      if (cancelled || !mounted) return;
      _controller.onDel(item);
    });
  }
}
