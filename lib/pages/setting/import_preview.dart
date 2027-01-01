import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/setting/catalog.dart';
import 'package:pilinarafuture/storage/local_storage.dart';

class SettingsImportCancelled implements Exception {
  const SettingsImportCancelled();
}

Future<void> previewSettingsImport(
  BuildContext context,
  Map<String, dynamic> input,
) async {
  if (!context.mounted) throw const SettingsImportCancelled();
  final preview = appStorage.prepareSettingsImport(input);
  final labels = {
    for (final (node, path) in catalogEntries())
      node.id: '$path › ${tr(node.title)}',
  };
  final merge = await showAppDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(tr('settings.import.title')),
      scrollable: true,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('settings.import.details', [
              preview.changes.length,
              preview.resets.length,
              preview.skipped,
            ]),
          ),
          for (final key in preview.changes) Text(labels[key] ?? key),
          if (preview.resets.isNotEmpty) ...[
            const Divider(),
            Text(
              tr('settings.import.reset'),
              style: Theme.of(ctx).textTheme.titleSmall,
            ),
            for (final key in preview.resets) Text(labels[key] ?? key),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text(tr('settings.cancel')),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(tr('settings.import.replace')),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(tr('settings.import.merge')),
        ),
      ],
    ),
  );
  if (merge == null) throw const SettingsImportCancelled();
  await preview.apply(merge: merge);
}
