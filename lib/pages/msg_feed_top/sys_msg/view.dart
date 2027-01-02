import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/gesture/linked_content.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/design/confirm_dialog.dart';
import 'package:pilinarafuture/design/list_tile.dart';
import 'package:pilinarafuture/features/dynamics/presentation/navigation.dart';
import 'package:pilinarafuture/features/messages/data/notices.dart';
import 'package:pilinarafuture/features/messages/presentation/notice_list.dart';
import 'package:pilinarafuture/features/messages/presentation/notices.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/msg/msg_sys/data.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/utils/id_utils.dart';

class SysMsgPage extends StatefulWidget {
  const SysMsgPage({super.key});

  @override
  State<SysMsgPage> createState() => _SysMsgPageState();
}

class _SysMsgPageState extends State<SysMsgPage> with ModelOwner {
  late final _controller = own(NoticeController(Notifications.system()));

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
      body: NoticeList(
        controller: _controller,
        itemBuilder: (context, item) => _buildItem(context, theme, item),
        system: true,
      ),
    );
  }

  Widget _buildItem(BuildContext context, ThemeData theme, MsgSysItem item) {
    void onLongPress() => showConfirmDialog(
      context: context,
      title: Text(
        tr('pages.msg_feed_top.sys_msg.view.text_a05abc4a'),
      ),
      onConfirm: () => _controller.onRemove(item.id),
    );
    return AppListTile(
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
          LinkBuilder(
            linkOwner: item,
            builder: (context, links) => Text.rich(
              _buildContent(theme, item.content ?? '', links),
              style: TextStyle(
                fontSize: 14,
                color: theme.colorScheme.onSurface.withValues(
                  alpha: 0.85,
                ),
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
  }

  InlineSpan _buildContent(ThemeData theme, String content, TextLinks links) {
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
                recognizer: links.tap()
                  ..onTap = () {
                    try {
                      nav.links.routeUrl(url);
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
                  recognizer: links.tap()
                    ..onTap = () {
                      nav.links.video(validAv, validBv);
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
                  recognizer: links.tap()
                    ..onTap = () {
                      openDynamicById(id: dynId).catchError(
                        (Object err) => SmartDialog.showToast(err.toString()),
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
              recognizer: links.tap()
                ..onTap = () {
                  nav.links.routeUrl(matchStr);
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
