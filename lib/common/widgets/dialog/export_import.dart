import 'dart:async' show FutureOr;
import 'dart:convert' show utf8, jsonDecode;
import 'dart:io';
import 'dart:typed_data' show Uint8List;

import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart' show Clipboard;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:re_highlight/languages/json.dart';
import 'package:re_highlight/re_highlight.dart';
import 'package:re_highlight/styles/base16/github.dart';
import 'package:re_highlight/styles/github-dark.dart';

import 'package:pilinarafuture/common/style.dart';
import 'package:pilinarafuture/common/widgets/dialog/simple_dialog_option.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/setting/import_preview.dart';
import 'package:pilinarafuture/utils/config_archive.dart';
import 'package:pilinarafuture/utils/date_utils.dart';
import 'package:pilinarafuture/utils/extension/file_ext.dart';
import 'package:pilinarafuture/utils/extension/theme_ext.dart';
import 'package:pilinarafuture/utils/platform_utils.dart';
import 'package:pilinarafuture/utils/storage_utils.dart';
import 'package:pilinarafuture/utils/utils.dart';

void exportToClipBoard({required ValueGetter<String> onExport}) {
  Utils.copyText(onExport());
}

void exportToLocalFile({
  required ValueGetter<String> onExport,
  required ValueGetter<String> localFileName,
}) {
  final res = utf8.encode(onExport());
  StorageUtils.saveBytes2File(
    name:
        'pilinarafuture_${localFileName()}_'
        '${DateFormatUtils.only0_9.format(DateTime.now())}.json',
    bytes: res,
  );
}

Future<void> importFromClipBoard<T>(
  BuildContext context, {
  required String title,
  required ValueGetter<String> onExport,
  required FutureOr<void> Function(T json) onImport,
  bool showConfirmDialog = true,
}) async {
  final data = await Clipboard.getData('text/plain');
  if (data?.text case final text? when (text.isNotEmpty)) {
    if (!context.mounted) return;
    final T json;
    final String formatText;
    try {
      json = jsonDecode(text);
      formatText = Utils.jsonEncoder.convert(json);
    } catch (e) {
      SmartDialog.showToast(
        tr('common.widgets.dialog.export_import.showtoast_8e515049', [e]),
      );
      return;
    }
    bool? executeImport;
    if (showConfirmDialog) {
      final highlight = Highlight()..registerLanguage('json', langJson);
      final result = highlight.highlight(code: formatText, language: 'json');
      late TextSpanRenderer renderer;
      bool? isDarkMode;
      executeImport = await showDialog<bool>(
        context: context,
        builder: (context) {
          final colorScheme = ColorScheme.of(context);
          final isDark = colorScheme.isDark;
          if (isDark != isDarkMode) {
            isDarkMode = isDark;
            renderer = TextSpanRenderer(
              null,
              isDark ? githubDarkTheme : githubTheme,
            );
            result.render(renderer);
          }
          return AlertDialog(
            title: Text(
              tr('common.widgets.dialog.export_import.text_85b720a1', [title]),
            ),
            content: SingleChildScrollView(child: Text.rich(renderer.span!)),
            actions: [
              TextButton(
                onPressed: () => finishRoute(context),
                child: Text(
                  tr('common.widgets.dialog.export_import.text_2cd0f3be'),
                  style: TextStyle(color: colorScheme.outline),
                ),
              ),
              TextButton(
                onPressed: () => finishRoute(context, true),
                child: Text(
                  tr('common.widgets.dialog.export_import.text_fac2a67a'),
                ),
              ),
            ],
          );
        },
      );
    } else {
      executeImport = true;
    }
    if (executeImport ?? false) {
      try {
        await onImport(json);
        SmartDialog.showToast(
          tr('common.widgets.dialog.export_import.showtoast_9911f5dc'),
        );
      } on SettingsImportCancelled {
        return;
      } catch (e) {
        SmartDialog.showToast(
          tr('common.widgets.dialog.export_import.showtoast_3a251a2a', [e]),
        );
      }
    }
  } else {
    SmartDialog.showToast(
      tr('common.widgets.dialog.export_import.showtoast_4a6ded4b'),
    );
    return;
  }
}

Future<void> importFromLocalFile<T>({
  required FutureOr<void> Function(T json) onImport,
}) async {
  final result = await FilePicker.pickFile(
    type: .custom,
    allowedExtensions: const ['json', 'txt'],
  );
  if (result != null) {
    final data = await result.xFile.readAsString();
    final T json;
    try {
      json = jsonDecode(data);
    } catch (e) {
      SmartDialog.showToast(
        tr('common.widgets.dialog.export_import.showtoast_8e515049', [e]),
      );
      return;
    }
    try {
      await onImport(json);
      SmartDialog.showToast(
        tr('common.widgets.dialog.export_import.showtoast_9911f5dc'),
      );
    } on SettingsImportCancelled {
      return;
    } catch (e) {
      SmartDialog.showToast(
        tr('common.widgets.dialog.export_import.showtoast_3a251a2a', [e]),
      );
    }
  }
}

void importFromInput<T>(
  BuildContext context, {
  required String title,
  required FutureOr<void> Function(T json) onImport,
}) {
  final key = GlobalKey<FormFieldState<String>>();
  late T json;
  String? forceErrorText;

  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(
        tr('common.widgets.dialog.export_import.text_74ddb602', [title]),
      ),
      constraints: Style.dialogFixedConstraints,
      content: TextFormField(
        key: key,
        minLines: 4,
        maxLines: 12,
        autofocus: true,
        decoration: const InputDecoration(
          border: OutlineInputBorder(),
          errorMaxLines: 3,
        ),
        validator: (value) {
          if (forceErrorText != null) return forceErrorText;
          try {
            json = jsonDecode(value!) as T;
            return null;
          } catch (e) {
            return tr(
              'common.widgets.dialog.export_import.validator_8e515049',
              [e],
            );
          }
        },
      ),
      actions: [
        TextButton(
          onPressed: () => finishRoute(context),
          child: Text(
            tr('common.widgets.dialog.export_import.text_2cd0f3be'),
            style: TextStyle(color: ColorScheme.of(context).outline),
          ),
        ),
        TextButton(
          onPressed: () async {
            if (key.currentState?.validate() == true) {
              try {
                await onImport(json);
                if (context.mounted) finishRoute(context);
                SmartDialog.showToast(
                  tr('common.widgets.dialog.export_import.showtoast_9911f5dc'),
                );
                return;
              } on SettingsImportCancelled {
                return;
              } catch (e) {
                forceErrorText = '导入失败：$e';
              }
              key.currentState?.validate();
              forceErrorText = null;
            }
          },
          child: Text(tr('common.widgets.dialog.export_import.text_fac2a67a')),
        ),
      ],
    ),
  );
}

Future<void> _exportAllDataToArchive() async {
  final name =
      'pilinarafuture_data_'
      '${DateFormatUtils.only0_9.format(DateTime.now())}.zip';
  if (PlatformUtils.isDesktop) {
    final path = await FilePicker.saveFile(fileName: name, bytes: Uint8List(0));
    if (path == null) {
      SmartDialog.showToast(
        tr('common.widgets.dialog.export_import.showtoast_fa316ddb'),
      );
      return;
    }
    try {
      final out = OutputFileStream(path.toFilePath());
      ConfigArchive.export(out);
      await out.close();
    } catch (e) {
      SmartDialog.showToast(
        tr('common.widgets.dialog.export_import.showtoast_8a0302dd', [e]),
      );
      File.fromUri(path).tryDel();
      return;
    }
  } else {
    final out = OutputMemoryStream();
    try {
      ConfigArchive.export(out);
    } catch (e) {
      out.closeSync();
      SmartDialog.showToast(
        tr('common.widgets.dialog.export_import.showtoast_8a0302dd', [e]),
      );
      return;
    }
    final path = await FilePicker.saveFile(
      fileName: name,
      bytes: out.getBytes(),
    );
    out.closeSync();
    if (path == null) {
      SmartDialog.showToast(
        tr('common.widgets.dialog.export_import.showtoast_fa316ddb'),
      );
    }
  }
}

Future<void> _importAllDataFromArchive(BuildContext context) async {
  final result = await FilePicker.pickFile(
    type: .custom,
    allowedExtensions: const ['zip'],
  );
  if (result == null) return;

  final Uint8List bytes;
  try {
    bytes = await result.readAsBytes();
  } catch (e) {
    SmartDialog.showToast(
      tr('common.widgets.dialog.export_import.showtoast_3a251a2a', [e]),
    );
    return;
  }

  if (!context.mounted) return;

  List<Widget> actions(BuildContext context) => [
    TextButton(
      onPressed: () => finishRoute(context),
      child: Text(
        tr('common.widgets.dialog.export_import.text_2cd0f3be'),
        style: TextStyle(color: ColorScheme.of(context).outline),
      ),
    ),
    TextButton(
      onPressed: () => finishRoute(context, true),
      child: Text(tr('common.widgets.dialog.export_import.text_7c969119')),
    ),
  ];

  final res = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(tr('common.widgets.dialog.export_import.text_f70b41ad')),
      content: Text(tr('common.widgets.dialog.export_import.text_7fd8d62c')),
      actions: actions(context),
    ),
  );

  if (res != true) return;

  try {
    final res = await ConfigArchive.import(
      bytes,
      onSettings: (data) => previewSettingsImport(context, data),
      onWarning: (warning) async {
        if (!context.mounted) return false;
        return await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                title: Text(
                  tr('common.widgets.dialog.export_import.text_4ffef8f3'),
                ),
                content: Text(warning),
                actions: actions(context),
              ),
            ) ??
            false;
      },
    );
    if (res != null) {
      SmartDialog.showToast(
        res.isEmpty
            ? tr('common.widgets.dialog.export_import.showtoast_9911f5dc')
            : tr('common.widgets.dialog.export_import.showtoast_b5f629cd', [
                res,
              ]),
      );
    }
  } on SettingsImportCancelled {
    return;
  } catch (e) {
    SmartDialog.showToast(
      tr('common.widgets.dialog.export_import.showtoast_3a251a2a', [e]),
    );
  }
}

Future<void> showDataImportExportDialog(BuildContext context) {
  final pageContext = context;
  return showDialog(
    context: context,
    builder: (context) {
      const style = TextStyle(fontSize: 15);
      return SimpleDialog(
        clipBehavior: .hardEdge,
        title: Text(tr('common.widgets.dialog.export_import.text_6152152b')),
        children: [
          DialogOption(
            child: Text(
              tr('common.widgets.dialog.export_import.text_5654fcaf'),
              style: style,
            ),
            onPressed: () {
              finishRoute(context);
              _exportAllDataToArchive();
            },
          ),
          DialogOption(
            child: Text(
              tr('common.widgets.dialog.export_import.text_579abbb7'),
              style: style,
            ),
            onPressed: () {
              finishRoute(context);
              _importAllDataFromArchive(pageContext);
            },
          ),
        ],
      );
    },
  );
}

Future<void> showImportExportDialog<T>(
  BuildContext context, {
  required String title,
  required ValueGetter<String> onExport,
  required FutureOr<void> Function(T json) onImport,
  required ValueGetter<String> localFileName,
}) => showDialog(
  context: context,
  builder: (context) {
    const style = TextStyle(fontSize: 15);
    return SimpleDialog(
      clipBehavior: .hardEdge,
      title: Text(
        tr('common.widgets.dialog.export_import.text_54ec2603', [title]),
      ),
      children: [
        DialogOption(
          child: Text(
            tr('common.widgets.dialog.export_import.text_f312d065'),
            style: style,
          ),
          onPressed: () {
            finishRoute(context);
            exportToClipBoard(onExport: onExport);
          },
        ),
        DialogOption(
          child: Text(
            tr('common.widgets.dialog.export_import.text_45dd76a1'),
            style: style,
          ),
          onPressed: () {
            finishRoute(context);
            exportToLocalFile(onExport: onExport, localFileName: localFileName);
          },
        ),
        Divider(
          height: 1,
          color: ColorScheme.of(context).outline.withValues(alpha: 0.1),
        ),
        DialogOption(
          child: Text(
            tr('common.widgets.dialog.export_import.text_2087c777'),
            style: style,
          ),
          onPressed: () {
            finishRoute(context);
            importFromInput<T>(context, title: title, onImport: onImport);
          },
        ),
        DialogOption(
          child: Text(
            tr('common.widgets.dialog.export_import.text_7eb31818'),
            style: style,
          ),
          onPressed: () {
            finishRoute(context);
            importFromClipBoard<T>(
              context,
              title: title,
              onExport: onExport,
              onImport: onImport,
            );
          },
        ),
        DialogOption(
          child: Text(
            tr('common.widgets.dialog.export_import.text_1a918ce9'),
            style: style,
          ),
          onPressed: () {
            finishRoute(context);
            importFromLocalFile<T>(onImport: onImport);
          },
        ),
      ],
    );
  },
);
