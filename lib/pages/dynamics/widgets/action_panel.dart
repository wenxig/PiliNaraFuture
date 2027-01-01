import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/dynamics/presentation/navigation.dart';
import 'package:pilinarafuture/features/dynamics/presentation/post_actions.dart';
import 'package:pilinarafuture/features/interactions/presentation/count_button.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/dynamics/result.dart';
import 'package:pilinarafuture/pages/dynamics_repost/view.dart';

class ActionPanel extends StatelessWidget {
  const ActionPanel({super.key, required this.item});
  final DynamicItemModel item;

  @override
  Widget build(BuildContext context) {
    final stats = item.modules.moduleStat;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        Expanded(
          child: RepostButton(
            id: item.idStr,
            stat: stats?.forward,
            editor: (done) => RepostPanel(
              item: item,
              onSuccess: done,
              replyInfo: item.basic?.replyInfo,
              mentionItem: item.modules.moduleAuthor?.mentionItem,
            ),
          ),
        ),
        Expanded(
          child: CountButton(
            icon: FontAwesomeIcons.comment,
            label: tr('pages.dynamics.widgets.action_panel.text_6849b825'),
            count: stats?.comment?.count,
            onPressed: () => openDynamic(item, isPush: true, viewComment: true),
          ),
        ),
        Expanded(
          child: PostLikeButton(id: item.idStr, stat: stats?.like),
        ),
      ],
    );
  }
}
