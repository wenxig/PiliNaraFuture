import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/pendant_avatar.dart';
import 'package:pilinarafuture/design/item_selection.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_mention/item.dart';
import 'package:pilinarafuture/utils/num_utils.dart';

class DynMentionItem extends StatelessWidget {
  const DynMentionItem({
    super.key,
    required this.item,
    required this.onTap,
    this.selection,
  });

  final MentionItem item;
  final VoidCallback onTap;
  final ItemSelection<MentionItem>? selection;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: ListTile(
        dense: true,
        onTap: onTap,
        visualDensity: .standard,
        leading: PendantAvatar(
          item.face,
          size: 42,
          mid: item.uid,
        ),
        title: Text(
          item.name ?? item.uid ?? '—',
          style: const TextStyle(fontSize: 14),
        ),
        subtitle: item.fans == null
            ? null
            : Text(
                tr('pages.dynamics_mention.widgets.item.text_4f8266c6', [
                  NumUtils.numFormat(item.fans),
                ]),
                style: TextStyle(color: ColorScheme.of(context).outline),
              ),
        trailing: switch (selection) {
          null => null,
          final selected => ListenableBuilder(
            listenable: selected,
            builder: (_, _) => Checkbox(
              value: selected.contains(item),
              onChanged: (_) => selected.toggle(item),
            ),
          ),
        },
      ),
    );
  }
}
