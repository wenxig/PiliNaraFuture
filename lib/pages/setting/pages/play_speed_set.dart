import 'dart:math';

import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/view_safe_area.dart';
import 'package:pilinarafuture/design/list_tile.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/disclosure.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/features/people/presentation/author_picker.dart';
import 'package:pilinarafuture/features/player/presentation/author_speed.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/video/author_play_speed.dart';
import 'package:pilinarafuture/pages/setting/widgets/switch_item.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/settings/projection.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/settings/speeds.dart';
import 'package:pilinarafuture/utils/filtering_text.dart';

class PlaySpeedPage extends StatelessWidget {
  const PlaySpeedPage({super.key});

  Future<void> _addAuthor(BuildContext context) async {
    final result = await showAuthorPicker(context);
    if (!context.mounted || result == null) return;
    final existing = prefs.authorPlaySpeeds[result.mid];
    if (existing != null) {
      SmartDialog.showToast(
        tr('pages.setting.pages.play_speed_set.showtoast_8802d22b'),
      );
    }
    final name = (existing != null && existing.name.isNotEmpty)
        ? existing.name
        : result.name;
    final saved = await showAuthorSpeed(
      context,
      mid: result.mid,
      name: name,
      title: tr('pages.setting.pages.play_speed_set.title_fc6e5464', [name]),
    );
    if (context.mounted && saved != null) {
      SmartDialog.showToast(
        tr('pages.setting.pages.play_speed_set.showtoast_1bd91a7d'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SimpleScaffold(
      appBar: AppBar(
        title: Text(tr('pages.setting.pages.play_speed_set.text_7cf512a0')),
        actions: [
          TextButton(
            onPressed: () => saveLocalChange(() => prefs.reset(K.speedsList)),
            child: Text(tr('pages.setting.pages.play_speed_set.text_cb5d682b')),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: ViewSafeArea(
        child: CustomScrollView(
          slivers: [
            SliverList.list(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 6, 14, 0),
                  child: Text(
                    tr('pages.setting.pages.play_speed_set.text_173c0689'),
                    style: TextStyle(color: theme.colorScheme.outline),
                  ),
                ),
                SettingsProjection<double>.builder(
                  keys: const [K.playSpeedDefault],
                  read: (settings) => settings.defaultSpeed,
                  builder: (_, speed) => AppListTile(
                    title: Text(
                      tr('pages.setting.pages.play_speed_set.text_36d80e8e'),
                    ),
                    subtitle: Text(speed.toString()),
                  ),
                ),
                SetSwitchItem(
                  title: tr(
                    'pages.setting.pages.play_speed_set.title_9e9fef11',
                  ),
                  subtitle: tr(
                    'pages.setting.pages.play_speed_set.subtitle_a47fd53c',
                  ),
                  field: K.enableAutoLongPressSpeed,
                ),
                SetSwitchItem(
                  title: tr(
                    'pages.setting.pages.play_speed_set.title_6ad44324',
                  ),
                  subtitle: tr(
                    'pages.setting.pages.play_speed_set.subtitle_27360293',
                  ),
                  field: K.enableLongPressSpeedLock,
                  onChanged: (enabled) {
                    if (!enabled) {
                      PlPlayerController.instance?.releaseSpeedLock();
                    }
                  },
                ),
                SettingsProjection<bool>.field(
                  K.enableAutoLongPressSpeed,
                  builder: (_, auto) => ListMorph(
                    open: !auto,
                    child: SettingsProjection<double>.builder(
                      keys: const [K.longPressSpeedDefault],
                      read: (settings) => settings.holdSpeed,
                      builder: (_, speed) => AppListTile(
                        title: Text(
                          tr(
                            'pages.setting.pages.play_speed_set.text_de112f61',
                          ),
                        ),
                        subtitle: Text(speed.toString()),
                      ),
                    ),
                  ),
                ),
                _Section(
                  title: tr('pages.setting.pages.play_speed_set.text_73aaedaa'),
                  padding: const EdgeInsets.fromLTRB(14, 20, 14, 10),
                  add: () => showAppDialog<void>(
                    context: context,
                    builder: (_) => const _AddSpeed(),
                  ),
                ),
                const _Presets(),
                _Section(
                  title: tr('pages.setting.pages.play_speed_set.text_b9c001b4'),
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
                  add: () => _addAuthor(context),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
                  child: Text(
                    tr('pages.setting.pages.play_speed_set.text_a0f2c2c1'),
                    style: TextStyle(
                      color: theme.colorScheme.outline,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            SettingsProjection<Map<int, AuthorPlaySpeed>>.field(
              K.authorPlaySpeeds,
              builder: (context, authors) {
                if (authors.isEmpty) {
                  return SliverToBoxAdapter(
                    child: AppListTile(
                      title: Text(
                        tr('pages.setting.pages.play_speed_set.text_30b625c9'),
                      ),
                      onTap: () => _addAuthor(context),
                    ),
                  );
                }
                final values = authors.values.toList(growable: false);
                return SliverList.builder(
                  itemCount: values.length,
                  itemBuilder: (context, index) {
                    final entry = values[index];
                    return _AuthorTile(key: ValueKey(entry.mid), entry: entry);
                  },
                );
              },
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: MediaQuery.viewPaddingOf(context).bottom + 100,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.padding,
    required this.add,
  });
  final String title;
  final EdgeInsets padding;
  final VoidCallback add;

  @override
  Widget build(BuildContext context) => Padding(
    padding: padding,
    child: Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        TextButton(
          onPressed: add,
          child: Text(tr('pages.setting.pages.play_speed_set.text_7a8a11ea')),
        ),
      ],
    ),
  );
}

class _AuthorTile extends StatelessWidget {
  const _AuthorTile({super.key, required this.entry});
  final AuthorPlaySpeed entry;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final compact =
          constraints.maxWidth < 360 ||
          MediaQuery.textScalerOf(context).scale(14) > 20;
      final uid = tr('pages.setting.pages.play_speed_set.text_92942a6d', [
        entry.mid,
      ]);
      final speed = tr('pages.setting.pages.play_speed_set.text_17c1da00', [
        entry.speed,
      ]);
      return AppListTile(
        title: Text(entry.name),
        subtitle: Text(compact ? '$uid · $speed' : uid),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!compact)
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: constraints.maxWidth * .3,
                ),
                child: Text(
                  speed,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            IconButton(
              tooltip: tr('pages.setting.pages.play_speed_set.title_63e9093c'),
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                final result = await prefs.editAuthor(
                  entry.mid,
                  expected: entry,
                  next: null,
                );
                if (speedMessage(result) case final message?) {
                  SmartDialog.showToast(message);
                }
              },
            ),
          ],
        ),
        onTap: () => showAuthorSpeed(
          context,
          mid: entry.mid,
          name: entry.name,
          title: tr('pages.setting.pages.play_speed_set.title_77e5b52f', [
            entry.name,
          ]),
        ),
      );
    },
  );
}

class _Presets extends StatelessWidget {
  const _Presets();

  Future<void> _edit(BuildContext context, double speed) async {
    final action = await showAppSheet<SpeedAction>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      clipBehavior: Clip.hardEdge,
      constraints: BoxConstraints(
        maxWidth: min(640, MediaQuery.sizeOf(context).shortestSide),
      ),
      builder: (context) => SettingsProjection<bool>.field(
        K.enableAutoLongPressSpeed,
        builder: (context, auto) {
          Widget option(SpeedAction action, IconData icon, String title) =>
              AppListTile(
                enabled: action != .hold || !auto,
                onTap: () => finishRoute(context, action),
                minLeadingWidth: 0,
                iconColor: Theme.of(context).colorScheme.onSurface,
                leading: Icon(icon, size: 21),
                title: Text(title, style: const TextStyle(fontSize: 14)),
              );
          return SingleChildScrollView(
            padding: EdgeInsets.only(
              top: 10,
              bottom: 25 + MediaQuery.viewPaddingOf(context).bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                option(
                  .defaultSpeed,
                  Icons.speed,
                  tr('pages.setting.pages.play_speed_set.title_94f9acbe'),
                ),
                option(
                  .hold,
                  Icons.speed_sharp,
                  tr('pages.setting.pages.play_speed_set.title_bb7b970d'),
                ),
                option(
                  .remove,
                  Icons.delete_outline,
                  tr('pages.setting.pages.play_speed_set.title_63e9093c'),
                ),
              ],
            ),
          );
        },
      ),
    );
    if (action == null || !context.mounted) return;
    final result = await prefs.editSpeed(action, speed);
    if (speedMessage(result) case final message?) {
      SmartDialog.showToast(message);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(18, 0, 18, 30),
    child: SettingsProjection<List<double>>.field(
      K.speedsList,
      builder: (context, speeds) => Wrap(
        spacing: 8,
        runSpacing: 2,
        children: [
          for (final speed in speeds)
            FilledButton.tonal(
              style: FilledButton.styleFrom(tapTargetSize: .padded),
              onPressed: () => _edit(context, speed),
              child: Text(speed.toString()),
            ),
        ],
      ),
    ),
  );
}

class _AddSpeed extends StatefulWidget {
  const _AddSpeed();
  @override
  State<_AddSpeed> createState() => _AddSpeedState();
}

class _AddSpeedState extends State<_AddSpeed> {
  String _text = '';
  String? _error;
  bool _saving = false;

  Future<void> _save() async {
    if (_saving) return;
    final value = double.tryParse(_text);
    if (value == null || !value.isFinite || value <= 0) {
      setState(() => _error = speedMessage(.invalid));
      return;
    }
    setState(() => _saving = true);
    final result = await prefs.editSpeed(.add, value);
    if (!mounted) return;
    if (result == .saved && dismissRoute(context)) return;
    setState(() {
      _error = speedMessage(result);
      _saving = false;
    });
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: AlertDialog(
      scrollable: true,
      title: Text(tr('pages.setting.pages.play_speed_set.text_c6428e35')),
      content: Padding(
        padding: const EdgeInsets.only(top: 12),
        child: TextFormField(
          autofocus: true,
          enabled: !_saving,
          keyboardType: const .numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: tr(
              'pages.setting.pages.play_speed_set.labeltext_314c39b8',
            ),
            border: const OutlineInputBorder(borderRadius: .all(.circular(6))),
            errorText: _error,
            errorMaxLines: 3,
          ),
          onChanged: (text) {
            _text = text;
            if (_error != null) setState(() => _error = null);
          },
          onFieldSubmitted: (_) => _save(),
          inputFormatters: FilteringText.decimal,
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => dismissRoute(context),
          child: Text(
            tr('pages.setting.pages.play_speed_set.text_2cd0f3be'),
            style: TextStyle(color: Theme.of(context).colorScheme.outline),
          ),
        ),
        TextButton(
          onPressed: _saving ? null : _save,
          child: Text(tr('pages.setting.pages.play_speed_set.text_36f33ada')),
        ),
      ],
    ),
  );
}
