import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/features/downloads/presentation/scope.dart';
import 'package:pilinarafuture/i18n/strings.dart';

/// 新建 / 重命名文件夹的名称输入。
Future<String?> showDownloadFolderNameDialog({
  required BuildContext context,
  required String title,
  String? initialValue,
}) async {
  final controller = TextEditingController(text: initialValue);
  final value = await showAppDialog<String>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: controller,
        autofocus: true,
        maxLines: 1,
        maxLength: 30,
        decoration: InputDecoration(
          hintText: tr(
            'pages.download.widgets.folder_dialog.hinttext_3606e77c',
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: Text(tr('pages.download.widgets.folder_dialog.text_2cd0f3be')),
        ),
        TextButton(
          onPressed: () {
            final text = controller.text.trim();
            if (text.isEmpty) {
              return;
            }
            Navigator.of(dialogContext).pop(text);
          },
          child: Text(tr('pages.download.widgets.folder_dialog.text_fac2a67a')),
        ),
      ],
    ),
  );
  controller.dispose();
  return value;
}

/// 选择要把视频加进哪些文件夹，可在对话框里直接新建一个。
Future<List<String>?> showDownloadFolderPickerDialog({
  required BuildContext context,
  String title = '添加到文件夹',
}) async {
  final folderService = context.downloads.folders;
  await folderService.waitForInitialization;
  if (!context.mounted) {
    return null;
  }
  final selectedIds = <String>{};
  return showAppDialog<List<String>>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text(title),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: SizedBox(
            width: double.maxFinite,
            child: SignalBuilder(
              builder: (_) {
                final folders = folderService.folders;
                if (folders.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Text(
                      tr('pages.download.widgets.folder_dialog.text_f538b5eb'),
                    ),
                  );
                }
                return SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: folders
                        .map(
                          (folder) => CheckboxListTile(
                            dense: true,
                            value: selectedIds.contains(folder.id),
                            title: Text(folder.title),
                            contentPadding: EdgeInsets.zero,
                            controlAffinity: ListTileControlAffinity.leading,
                            onChanged: (value) {
                              if (value == true) {
                                selectedIds.add(folder.id);
                              } else {
                                selectedIds.remove(folder.id);
                              }
                              setState(() {});
                            },
                          ),
                        )
                        .toList(),
                  ),
                );
              },
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              final name = await showDownloadFolderNameDialog(
                context: dialogContext,
                title: tr(
                  'pages.download.widgets.folder_dialog.title_84244abc',
                ),
                initialValue: folderService.buildDefaultFolderTitle(),
              );
              if (name == null) {
                return;
              }
              final folder = await folderService.createFolder(name);
              selectedIds.add(folder.id);
              setState(() {});
            },
            child: Text(
              tr('pages.download.widgets.folder_dialog.text_84244abc'),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(
              tr('pages.download.widgets.folder_dialog.text_2cd0f3be'),
            ),
          ),
          TextButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(selectedIds.toList()),
            child: Text(
              tr('pages.download.widgets.folder_dialog.text_c0b3fbff'),
            ),
          ),
        ],
      ),
    ),
  );
}
