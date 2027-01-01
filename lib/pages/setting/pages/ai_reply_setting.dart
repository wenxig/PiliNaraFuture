import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/menu/popup.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/features/replies/application/filter.dart';
import 'package:pilinarafuture/features/replies/data/avatar_model.dart';
import 'package:pilinarafuture/features/replies/data/feedback.dart';
import 'package:pilinarafuture/features/replies/domain/review_policy.dart';
import 'package:pilinarafuture/features/replies/presentation/feedback_export.dart';
import 'package:pilinarafuture/i18n/reply_strings.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/setting/pages/ai_reply_log.dart';

class AiReplySetting extends StatefulWidget {
  const AiReplySetting({super.key});

  @override
  State<AiReplySetting> createState() => _AiReplySettingState();
}

class _AiReplySettingState extends State<AiReplySetting> {
  final filter = ReplyFilter.instance;
  final records = ReplyFeedback.records;
  bool exporting = false;

  Future<void> _editThreshold(String key, String title) async {
    final config = filter.config;
    final current = config[key] as int;
    final min = key == 'textHighThreshold'
        ? (config['textLowThreshold'] as int) + 1
        : 0;
    final max = key == 'textLowThreshold'
        ? (config['textHighThreshold'] as int) - 1
        : 100;
    var value = current;
    final result = await showAppDialog<int>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(title),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('$value%'),
              Slider(
                min: min.toDouble(),
                max: max.toDouble(),
                divisions: max > min ? max - min : null,
                value: value.toDouble(),
                label: '$value%',
                onChanged: max == min
                    ? null
                    : (next) => setDialogState(() => value = next.round()),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                tr('pages.setting.pages.ai_reply_setting.text_2cd0f3be'),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, value),
              child: Text(
                tr('pages.setting.pages.ai_reply_setting.text_a3030bf8'),
              ),
            ),
          ],
        ),
      ),
    );
    if (result != null) await filter.update({key: result});
  }

  Future<void> _pickBaseline(String current) async {
    final selected = await showDatePicker(
      context: context,
      initialDate: DateTime.parse(current),
      firstDate: DateTime(1900),
      lastDate: DateTime(9999, 12, 31),
    );
    if (selected != null) {
      await filter.update({
        'baselineDate': selected.toIso8601String().split('T').first,
      });
    }
  }

  Future<void> _export() async {
    setState(() => exporting = true);
    try {
      await exportReplyFeedback();
    } catch (error) {
      SmartDialog.showToast(
        tr('pages.setting.pages.ai_reply_setting.showtoast_8a0302dd', [error]),
      );
    } finally {
      if (mounted) setState(() => exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final model = filter.model;
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('pages.setting.pages.ai_reply_setting.text_48750c8c')),
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: filter,
          builder: (context, _) {
            final config = filter.policy;
            return ListView(
              children: [
                ListTile(
                  title: Text(
                    tr('pages.setting.pages.ai_reply_setting.text_583d97fc'),
                  ),
                  subtitle: Text(
                    tr('pages.setting.pages.ai_reply_setting.text_129b0f5c'),
                  ),
                  trailing: MorphDropdown<ReviewPreset>(
                    value: config.preset,
                    items: ReviewPreset.values
                        .map(
                          (name) => DropdownMenuItem(
                            value: name,
                            child: Text(replyPresetLabel(name.key)),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) filter.selectPreset(value.key);
                    },
                  ),
                ),
                if (config.preset == ReviewPreset.custom) ...[
                  ListTile(
                    title: Text(
                      tr('pages.setting.pages.ai_reply_setting.text_93cf64b0'),
                    ),
                    dense: true,
                  ),
                  ReorderableListView(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    onReorderItem: (oldIndex, newIndex) {
                      final rules = config.custom.toList();
                      final rule = rules.removeAt(oldIndex);
                      rules.insert(newIndex, rule);
                      filter.reorderCustomRules(rules);
                    },
                    children: [
                      for (final key in config.custom)
                        ListTile(
                          key: ValueKey(key),
                          title: Text(
                            switch (key) {
                              ReviewStage.text => tr('reply.checkText'),
                              ReviewStage.username => tr('reply.checkUsername'),
                              ReviewStage.image => tr('reply.checkAvatar'),
                            },
                          ),
                          trailing: const Icon(Icons.drag_handle),
                        ),
                    ],
                  ),
                ],
                SwitchListTile(
                  title: Text(
                    tr('pages.setting.pages.ai_reply_setting.text_bae36495'),
                  ),
                  subtitle: Text(
                    ReplyFilter.supported
                        ? tr(
                            'pages.setting.pages.ai_reply_setting.text_d1289a45',
                          )
                        : tr(
                            'pages.setting.pages.ai_reply_setting.text_c3287291',
                          ),
                  ),
                  value: filter.enabled,
                  onChanged: ReplyFilter.supported
                      ? (value) => filter.update({'enabled': value})
                      : null,
                ),
                SwitchListTile(
                  title: Text(
                    tr('pages.setting.pages.ai_reply_setting.text_41d893bd'),
                  ),
                  subtitle: Text(
                    tr('pages.setting.pages.ai_reply_setting.text_9ebb2a69'),
                  ),
                  value: config.baselineEnabled,
                  onChanged: (value) =>
                      filter.update({'baselineEnabled': value}),
                ),
                ListTile(
                  title: Text(
                    tr('pages.setting.pages.ai_reply_setting.text_a674adec'),
                  ),
                  trailing: Text(config.baselineDate),
                  enabled: config.baselineEnabled,
                  onTap: () => _pickBaseline(config.baselineDate),
                ),
                SwitchListTile(
                  title: Text(
                    tr('pages.setting.pages.ai_reply_setting.text_f3229358'),
                  ),
                  subtitle: Text(
                    tr('pages.setting.pages.ai_reply_setting.text_7b42daa5'),
                  ),
                  value: config.followRetention,
                  onChanged: (value) =>
                      filter.update({'followRetention': value}),
                ),
                ListTile(
                  title: Text(
                    tr('pages.setting.pages.ai_reply_setting.text_095406b5'),
                  ),
                  subtitle: Text(
                    tr('pages.setting.pages.ai_reply_setting.text_2201426d'),
                  ),
                  trailing: Text('${config.low}%'),
                  onTap: () => _editThreshold(
                    'textLowThreshold',
                    tr(
                      'pages.setting.pages.ai_reply_setting.editthreshold_095406b5',
                    ),
                  ),
                ),
                ListTile(
                  title: Text(
                    tr('pages.setting.pages.ai_reply_setting.text_ac00a099'),
                  ),
                  subtitle: Text(
                    tr('pages.setting.pages.ai_reply_setting.text_c9d54670'),
                  ),
                  trailing: Text('${config.high}%'),
                  onTap: () => _editThreshold(
                    'textHighThreshold',
                    tr(
                      'pages.setting.pages.ai_reply_setting.editthreshold_ac00a099',
                    ),
                  ),
                ),
                ListTile(
                  title: Text(
                    tr('pages.setting.pages.ai_reply_setting.text_67155590'),
                  ),
                  subtitle: Text(
                    tr('pages.setting.pages.ai_reply_setting.text_4f91b8ec'),
                  ),
                  trailing: Text('${config.image}%'),
                  onTap: () => _editThreshold(
                    'imageThreshold',
                    tr(
                      'pages.setting.pages.ai_reply_setting.editthreshold_67155590',
                    ),
                  ),
                ),
                const Divider(),
                ListTile(
                  title: Text(
                    tr('pages.setting.pages.ai_reply_setting.text_6a321206'),
                  ),
                  dense: true,
                ),
                ListTile(
                  title: Text(
                    tr('pages.setting.pages.ai_reply_setting.text_63c88739'),
                  ),
                  subtitle: Text(
                    tr('pages.setting.pages.ai_reply_setting.text_8989bac3', [
                      ReplyAvatarModel.version,
                    ]),
                  ),
                ),
                ValueListenableBuilder(
                  valueListenable: model.progress,
                  builder: (context, progress, _) {
                    final installed = model.installed.value;
                    final cancel =
                        progress?.phase == ModelPhase.download ||
                        progress?.phase == ModelPhase.verify;
                    final tooltip = cancel
                        ? 'reply.model.cancel'
                        : installed
                        ? 'pages.setting.pages.ai_reply_setting.tooltip_11c67ef2'
                        : 'pages.setting.pages.ai_reply_setting.tooltip_bac34140';
                    final text = switch (progress?.phase) {
                      ModelPhase.download => tr(
                        'pages.setting.pages.ai_reply_setting.text_1d1ee5b1',
                        [progress!.percent],
                      ),
                      ModelPhase.verify => tr('reply.model.verifying'),
                      ModelPhase.install => tr('reply.model.installing'),
                      ModelPhase.cancel => tr('reply.model.cancelling'),
                      ModelPhase.remove => tr('reply.model.removing'),
                      null => tr(
                        installed
                            ? 'pages.setting.pages.ai_reply_setting.text_7a0479cb'
                            : 'pages.setting.pages.ai_reply_setting.text_e6b6c696',
                      ),
                    };
                    return ListTile(
                      title: Text(
                        tr(
                          'pages.setting.pages.ai_reply_setting.text_2dd9cf14',
                        ),
                      ),
                      subtitle: Text(text),
                      trailing: IconButton(
                        tooltip: tr(tooltip),
                        icon: Icon(
                          cancel
                              ? Icons.close
                              : installed
                              ? Icons.delete_outline
                              : Icons.download_outlined,
                        ),
                        onPressed: !ReplyFilter.supported
                            ? null
                            : cancel
                            ? model.cancel
                            : progress != null
                            ? null
                            : () async {
                                try {
                                  await (installed
                                      ? model.remove()
                                      : model.download());
                                } catch (error) {
                                  if (context.mounted) {
                                    SmartDialog.showToast(
                                      tr(
                                        'pages.setting.pages.ai_reply_setting.showtoast_fe542b4f',
                                        [error],
                                      ),
                                    );
                                  }
                                }
                              },
                      ),
                    );
                  },
                ),
                const Divider(),
                SwitchListTile(
                  title: Text(
                    tr('pages.setting.pages.ai_reply_setting.text_02ddff39'),
                  ),
                  subtitle: Text(
                    tr('pages.setting.pages.ai_reply_setting.text_04080d13'),
                  ),
                  value: config.logging,
                  onChanged: (value) => filter.update({'logging': value}),
                ),
                ListTile(
                  title: Text(
                    tr('pages.setting.pages.ai_reply_setting.text_52593f1e'),
                  ),
                  subtitle: Text(
                    tr('pages.setting.pages.ai_reply_setting.text_e61cfff7'),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const AiReplyLogPage(),
                    ),
                  ),
                ),
                FutureBuilder(
                  future: records,
                  builder: (context, result) {
                    final box = result.data;
                    return StreamBuilder(
                      stream: box?.watch(),
                      builder: (context, _) {
                        final count = box?.length ?? 0;
                        return ListTile(
                          leading: const Icon(Icons.archive_outlined),
                          title: Text(
                            tr(
                              'pages.setting.pages.ai_reply_setting.text_92ccc89c',
                            ),
                          ),
                          subtitle: Text(
                            result.hasError
                                ? tr(
                                    'pages.setting.pages.ai_reply_setting.text_18a8007e',
                                    [result.error],
                                  )
                                : tr(
                                    'pages.setting.pages.ai_reply_setting.text_9562fb35',
                                    [count],
                                  ),
                          ),
                          enabled: count > 0 && !exporting,
                          onTap: _export,
                        );
                      },
                    );
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
