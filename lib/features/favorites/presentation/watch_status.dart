import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/i18n/strings.dart';

enum WatchStatus {
  planned(1, 'favorites.status.planned'),
  watching(2, 'favorites.status.watching'),
  watched(3, 'favorites.status.watched');

  const WatchStatus(this.code, this._key);
  final int code;
  final String _key;
  String get title => tr(_key);
}

enum FollowTarget {
  anime(1),
  series(2);

  const FollowTarget(this.code);
  final int code;

  String get follow => switch (this) {
    anime => tr('favorites.anime.follow'),
    series => tr('favorites.series.follow'),
  };

  String get following => switch (this) {
    anime => tr('favorites.anime.following'),
    series => tr('favorites.series.following'),
  };

  String get unfollow => switch (this) {
    anime => tr('favorites.anime.unfollow'),
    series => tr('favorites.series.unfollow'),
  };
}

Future<void> showPgcFollowDialog({
  required BuildContext context,
  required FollowTarget target,
  required int followStatus,
  required ValueChanged<int> onUpdateStatus,
}) async {
  final action = await showAppDialog<int>(
    context: context,
    builder: (context) {
      Widget action(int code, String label) {
        final selected = followStatus == code && code != -1;
        return ListTile(
          dense: true,
          enabled: !selected,
          title: Padding(
            padding: const EdgeInsets.only(left: 10),
            child: Text(label, style: const TextStyle(fontSize: 14)),
          ),
          trailing: selected ? const Icon(size: 22, Icons.check) : null,
          onTap: selected ? null : () => finishRoute(context, code),
        );
      }

      return SimpleDialog(
        clipBehavior: Clip.hardEdge,
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        children: [
          for (final status in WatchStatus.values.reversed)
            action(
              status.code,
              tr('common.widgets.dialog.dialog.text_9192396f', [status.title]),
            ),
          action(-1, target.unfollow),
        ],
      );
    },
  );
  if (action != null && context.mounted) onUpdateStatus(action);
}
