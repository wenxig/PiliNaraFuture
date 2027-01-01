import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/confirm_dialog.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/domain/numbers.dart';
import 'package:pilinarafuture/features/downloads/presentation/scope.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/download/bili_download_entry_info.dart';
import 'package:pilinarafuture/models_new/download/download_folder.dart';
import 'package:pilinarafuture/models_new/download/download_info.dart';
import 'package:pilinarafuture/services/download/download_library_service.dart';

/// 删除前的统一确认。
///
/// 缓存只有一层，所以不再区分「移出分组」与「删除文件」，只报出涉及多少条、
/// 会释放多少空间。
Future<bool> showDeleteConfirm({
  required BuildContext context,
  required Iterable<BiliDownloadEntryInfo> entries,
  String? title,
  String? confirmText,
}) {
  final list = DownloadLibraryService.uniqueEntries(entries);
  if (list.isEmpty) {
    return Future.value(false);
  }
  final totalBytes = list.fold<int>(0, (sum, entry) => sum + entry.totalBytes);
  final messages = <String>[
    tr('pages.download.utils.cache_delete_confirm.messages_3e4f8696', [
      list.length,
      totalBytes.formatSize,
    ]),
    tr('pages.download.utils.cache_delete_confirm.messages_0e31f451'),
  ];
  final colorScheme = ColorScheme.of(context);
  return showAppDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(
        title ??
            (list.length == 1
                ? tr('pages.download.utils.cache_delete_confirm.text_f1ef73e1')
                : tr(
                    'pages.download.utils.cache_delete_confirm.text_410071c0',
                  )),
      ),
      content: Builder(
        builder: (context) {
          final textStyle = Theme.of(context).textTheme.bodySmall
              ?.copyWith(height: 1.3);
          return Column(
            spacing: 8,
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final message in messages) Text(message, style: textStyle),
            ],
          );
        },
      ),
      actions: [
        TextButton(
          onPressed: () => dismissRoute(context),
          child: Text(
            tr('pages.download.utils.cache_delete_confirm.text_2cd0f3be'),
            style: TextStyle(color: colorScheme.outline),
          ),
        ),
        TextButton(
          onPressed: () => finishRoute(context, true),
          child: Text(
            confirmText ??
                tr('pages.download.utils.cache_delete_confirm.text_2f9daa82'),
            style: TextStyle(color: colorScheme.error),
          ),
        ),
      ],
    ),
  ).then((value) => value ?? false);
}

Future<bool> _withLoading(Future<void> Function() work) async {
  SmartDialog.showLoading<void>();
  try {
    await work();
    return true;
  } finally {
    SmartDialog.dismiss<void>();
  }
}

/// 确认后删除给定条目。
Future<bool> confirmDeleteEntries({
  required BuildContext context,
  required Iterable<BiliDownloadEntryInfo> entries,
  String? title,
}) async {
  final list = DownloadLibraryService.uniqueEntries(entries);
  if (list.isEmpty) {
    return false;
  }
  final library = context.downloads.library;
  if (!await showDeleteConfirm(context: context, entries: list, title: title)) {
    return false;
  }
  return _withLoading(() => library.deleteEntries(list));
}

/// 确认后按目录整块删除页/合集，确认里报出涉及多少条缓存与总体积。
Future<bool> confirmDeletePages({
  required BuildContext context,
  required Iterable<DownloadPageInfo> pages,
  String? title,
}) async {
  final pageList = pages.toList();
  final entries = DownloadLibraryService.uniqueEntries([
    for (final page in pageList) ...page.entries,
  ]);
  if (entries.isEmpty) {
    return false;
  }
  final library = context.downloads.library;
  if (!await showDeleteConfirm(
    context: context,
    entries: entries,
    title: title,
  )) {
    return false;
  }
  return _withLoading(() => library.deletePages(pageList));
}

/// 确认后把条目移出当前文件夹。
///
/// 与删除缓存分属两件事：这里只解开关联，因此不报体积、不列缓存数量。
Future<bool> confirmRemoveFromFolders({
  required BuildContext context,
  required String folderId,
  required Iterable<DownloadFolderItem> items,
}) async {
  final list = items.toList(growable: false);
  if (list.isEmpty) {
    return false;
  }
  final folderService = context.downloads.folders;
  final confirmed = await showConfirmDialog(
    context: context,
    title: Text(
      list.length == 1
          ? tr('pages.download.utils.cache_delete_confirm.text_762e37ba')
          : tr('pages.download.utils.cache_delete_confirm.text_a4ab3dd6'),
    ),
    content: Text(
      tr('pages.download.utils.cache_delete_confirm.text_eece0378'),
    ),
  );
  if (!confirmed) {
    return false;
  }
  return _withLoading(() async {
    await folderService.removeItemsFromFolders(list, [folderId]);
  });
}

/// 确认后删除文件夹，只删关联，不动缓存文件。
Future<bool> confirmDeleteFolders({
  required BuildContext context,
  required Iterable<DownloadFolder> folders,
}) async {
  final list = folders.toList();
  if (list.isEmpty) {
    return false;
  }
  final folderService = context.downloads.folders;
  final confirmed = await showConfirmDialog(
    context: context,
    title: Text(
      list.length == 1
          ? tr('pages.download.utils.cache_delete_confirm.text_30407365')
          : tr('pages.download.utils.cache_delete_confirm.text_c41953c9'),
    ),
    content: Text(
      tr('pages.download.utils.cache_delete_confirm.text_b05003dc'),
    ),
  );
  if (!confirmed) {
    return false;
  }

  for (final folder in list) {
    await folderService.deleteFolder(folder.id);
  }
  return true;
}
