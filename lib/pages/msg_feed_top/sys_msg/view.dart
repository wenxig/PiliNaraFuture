import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart' hide ListTile;
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/skeleton/msg_feed_sys_msg_.dart';
import 'package:pilinarafuture/common/sliver_single_child_delegate.dart';
import 'package:pilinarafuture/common/widgets/flutter/list_tile.dart';
import 'package:pilinarafuture/common/widgets/flutter/refresh_indicator.dart';
import 'package:pilinarafuture/common/widgets/gesture/tap_gesture_recognizer.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/design/confirm_dialog.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/msg/msg_sys/data.dart';
import 'package:pilinarafuture/pages/msg_feed_top/sys_msg/controller.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/utils/app_scheme.dart';
import 'package:pilinarafuture/utils/id_utils.dart';
import 'package:pilinarafuture/utils/page_utils.dart';
import 'package:pilinarafuture/utils/platform_utils.dart';

class SysMsgPage extends StatefulWidget {
  const SysMsgPage({super.key});

  @override
  State<SysMsgPage> createState() => _SysMsgPageState();
}

class _SysMsgPageState extends State<SysMsgPage> with ModelOwner {
  late final _sysMsgController = own(SysMsgController());

  static final RegExp _urlRegExp = RegExp(
    r'#\{([^}]*)\}\{([^}]*)\}|https?:\/\/[^\s/\$.?#].[^\s]*|www\.[^\s/\$.?#].[^\s]*|【(.*?)】|（(\d+)）',
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SimpleScaffold(
      appBar: AppBar(
        title: Text(tr('pages.msg_feed_top.sys_msg.view.text_94b7513e')),
      ),
      body: refreshIndicator(
        onRefresh: _sysMsgController.onRefresh,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.viewPaddingOf(context).bottom + 100,
              ),
              sliver: SignalBuilder(
                builder: (_) =>
                    _buildBody(theme, _sysMsgController.loadingState.value),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(
    ThemeData theme,
    LoadingState<List<MsgSysItem>?> loadingState,
  ) {
    switch (loadingState) {
      case Loading():
        return const SliverSafeArea(
          top: false,
          bottom: false,
          sliver: SliverPrototypeExtentList(
            prototypeItem: MsgFeedSysMsgSkeleton(),
            delegate: SliverSingleChildDelegate(
              count: 12,
              child: MsgFeedSysMsgSkeleton(),
            ),
          ),
        );
      case Success(:final response):
        if (response != null && response.isNotEmpty) {
          final divider = Divider(
            indent: 72,
            endIndent: 20,
            height: 6,
            color: Colors.grey.withValues(alpha: 0.1),
          );
          return SliverList.separated(
            itemCount: response.length,
            itemBuilder: (context, int index) {
              if (index == response.length - 1) {
                _sysMsgController.onLoadMore();
              }
              final item = response[index];
              void onLongPress() => showConfirmDialog(
                context: context,
                title: Text(
                  tr('pages.msg_feed_top.sys_msg.view.text_a05abc4a'),
                ),
                onConfirm: () => _sysMsgController.onRemove(item.id, index),
              );
              return ListTile(
                safeArea: true,
                onLongPress: onLongPress,
                onSecondaryTap: PlatformUtils.isMobile ? null : onLongPress,
                title: Text(
                  "${item.title}",
                  style: theme.textTheme.titleMedium,
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 4),
                    Text.rich(
                      _buildContent(theme, item.content ?? ''),
                      style: TextStyle(
                        fontSize: 14,
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.85,
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        "${item.timeAt}",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium!.copyWith(
                          fontSize: 13,
                          color: theme.colorScheme.outline,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
            separatorBuilder: (context, index) => divider,
          );
        }
        return HttpError(onReload: _sysMsgController.onReload);
      case Failure(:final errMsg):
        return HttpError(errMsg: errMsg, onReload: _sysMsgController.onReload);
    }
  }

  InlineSpan _buildContent(ThemeData theme, String content) {
    final List<InlineSpan> spanChildren = <InlineSpan>[];
    content.splitMapJoin(
      _urlRegExp,
      onMatch: (Match match) {
        final matchStr = match[0]!;
        if (matchStr.startsWith('#')) {
          try {
            final url = match[2]!.replaceAll('"', '');
            spanChildren.add(
              TextSpan(
                text: match[1],
                style: TextStyle(color: theme.colorScheme.primary),
                recognizer: NoDeadlineTapGestureRecognizer()
                  ..onTap = () {
                    try {
                      PiliScheme.routePushFromUrl(url);
                    } catch (err) {
                      SmartDialog.showToast(err.toString());
                    }
                  },
              ),
            );
          } catch (e) {
            spanChildren.add(TextSpan(text: matchStr));
          }
        } else if (matchStr.startsWith('【')) {
          try {
            final isBV = match[3]!.startsWith('BV');
            final int validAv;
            final String validBv;
            if (isBV) {
              validBv = match[3]!;
              validAv = IdUtils.bv2av(validBv);
            } else {
              validAv = int.parse(match[3]!);
              validBv = IdUtils.av2bv(validAv);
            }
            spanChildren
              ..add(const TextSpan(text: '【'))
              ..add(
                TextSpan(
                  text: match[3],
                  style: TextStyle(color: theme.colorScheme.primary),
                  recognizer: NoDeadlineTapGestureRecognizer()
                    ..onTap = () {
                      PiliScheme.videoPush(validAv, validBv);
                    },
                ),
              )
              ..add(const TextSpan(text: '】'));
          } catch (e) {
            spanChildren.add(TextSpan(text: matchStr));
          }
        } else if (matchStr.startsWith('（')) {
          try {
            final dynId = match[4]!; // check dynId
            spanChildren
              ..add(const TextSpan(text: '（'))
              ..add(
                TextSpan(
                  text: tr('pages.msg_feed_top.sys_msg.view.text_04296063'),
                  style: TextStyle(color: theme.colorScheme.primary),
                  recognizer: NoDeadlineTapGestureRecognizer()
                    ..onTap = () {
                      PageUtils.pushDynFromId(id: dynId).catchError(
                        (err) => SmartDialog.showToast(err.toString()),
                      );
                    },
                ),
              )
              ..add(const TextSpan(text: '）'));
          } catch (e) {
            spanChildren.add(TextSpan(text: matchStr));
          }
        } else {
          spanChildren.add(
            TextSpan(
              text: tr('pages.msg_feed_top.sys_msg.view.text_d66bdac3'),
              style: TextStyle(color: theme.colorScheme.primary),
              recognizer: NoDeadlineTapGestureRecognizer()
                ..onTap = () {
                  PiliScheme.routePushFromUrl(matchStr);
                },
            ),
          );
        }
        return '';
      },
      onNonMatch: (String nonMatchStr) {
        spanChildren.add(TextSpan(text: nonMatchStr));
        return '';
      },
    );
    return TextSpan(children: spanChildren);
  }
}
