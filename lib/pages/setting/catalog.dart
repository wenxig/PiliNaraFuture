import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/menu/popup.dart';
import 'package:pilinarafuture/design/motion/disclosure.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/shorts_background_mode.dart';
import 'package:pilinarafuture/pages/article/listen/settings_view.dart';
import 'package:pilinarafuture/pages/setting/models/style_settings.dart'
    show showReadingSettings;
import 'package:pilinarafuture/pages/setting/pages/ai_reply_setting.dart';
import 'package:pilinarafuture/pages/setting/widgets/browser_relay_dialog.dart';
import 'package:pilinarafuture/pages/setting/widgets/network_proxy_dialog.dart';
import 'package:pilinarafuture/pages/setting/widgets/settings_slider.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/utils/cache_manager.dart';

bool _visible(Node node) => !node.mobileOnly || PlatformUtils.isMobile;

Node? findSettingNode(String id, [List<Node> roots = categories]) {
  final stack = roots.toList();
  while (stack.isNotEmpty) {
    final node = stack.removeLast();
    if (!_visible(node)) continue;
    if (node.id == id) return node;
    stack.addAll(node.children);
  }
  return null;
}

Iterable<(Node, String)> catalogEntries([List<Node> roots = categories]) sync* {
  final stack = [for (final n in roots.reversed) (n, '')];
  while (stack.isNotEmpty) {
    final (n, path) = stack.removeLast();
    if (!_visible(n)) continue;
    if (n.children.isEmpty) {
      yield (n, path);
    } else {
      final next = [if (path.isNotEmpty) path, tr(n.title)].join(' › ');
      for (final child in n.children.reversed) {
        stack.add((child, next));
      }
    }
  }
}

class CatalogPage extends StatefulWidget {
  const CatalogPage({super.key, this.group, this.embedded = false});
  final Node? group;
  final bool embedded;
  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  String query = '';
  bool modified = false;
  @override
  Widget build(BuildContext context) {
    final group = widget.group;
    if (group != null && group.children.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(tr('settings.all'))),
        body: SafeArea(
          child: ListView(children: [CatalogTile(node: group)]),
        ),
      );
    }
    final roots = (widget.group?.children ?? categories)
        .where(_visible)
        .toList();
    return Scaffold(
      appBar: widget.embedded
          ? null
          : AppBar(title: Text(tr(widget.group?.title ?? 'settings.all'))),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search),
                        hintText: tr(
                          'pages.settings_search.view.hinttext_44ce7ae9',
                        ),
                      ),
                      onChanged: (v) =>
                          setState(() => query = v.trim().toLowerCase()),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: Text(tr('settings.changed')),
                    selected: modified,
                    onSelected: (v) => setState(() => modified = v),
                  ),
                ],
              ),
            ),
            Expanded(
              child: StreamBuilder(
                stream: prefs.changes,
                builder: (context, _) {
                  if (query.isNotEmpty || modified) {
                    final results = catalogEntries(roots).where((entry) {
                      final (n, path) = entry;
                      if (modified &&
                          (n.field == null || !prefs.modified(n.field!))) {
                        return false;
                      }
                      return [
                        path,
                        tr(n.title),
                        if (n.description != null) tr(n.description!),
                        if (n.field is BackgroundKey)
                          ...ShortsBackgroundMode.values.map((e) => e.label),
                      ].join(' ').toLowerCase().contains(query);
                    }).toList();
                    if (results.isEmpty) {
                      return Center(child: Text(tr('settings.empty')));
                    }
                    return ListView.builder(
                      itemCount: results.length,
                      itemBuilder: (context, i) {
                        final (n, path) = results[i];
                        return CatalogTile(
                          key: ValueKey(n.id),
                          node: n,
                          path: path,
                        );
                      },
                    );
                  }
                  return ListView.builder(
                    itemCount: roots.length,
                    itemBuilder: (context, i) {
                      final n = roots[i];
                      if (n.children.isEmpty) return CatalogTile(node: n);
                      if (widget.group != null &&
                          n.children.length <= 5 &&
                          n.children.every((e) => e.children.isEmpty)) {
                        final rows = [
                          for (final c in n.children.where(_visible))
                            CatalogTile(node: c),
                        ];
                        if (rows.length <= 2) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  16,
                                  16,
                                  4,
                                ),
                                child: Text(
                                  tr(n.title),
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                              ),
                              ...rows,
                            ],
                          );
                        }
                        return MorphExpansionTile(
                          key: PageStorageKey(n.id),
                          title: Text(tr(n.title)),
                          children: rows,
                        );
                      }
                      return ListTile(
                        leading: Icon(n.icon ?? Icons.folder_outlined),
                        title: Text(tr(n.title)),
                        subtitle: Text(
                          n.children
                              .where(_visible)
                              .take(3)
                              .map((c) => tr(c.title))
                              .join(' · '),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => CatalogPage(group: n),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CatalogTile extends StatefulWidget {
  const CatalogTile({super.key, required this.node, this.path = ''});
  final Node node;
  final String path;
  @override
  State<CatalogTile> createState() => _CatalogTileState();
}

class _CatalogTileState extends State<CatalogTile> {
  bool busy = false;
  Future<void> run(Future<void> Function() task) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await task();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(tr('settings.error'))));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> execute(Node n) async {
    if (n.action != SettingAction.clearCache) {
      if (n.action == SettingAction.networkProxy) {
        await showAppDialog<bool>(
          context: context,
          builder: (_) =>
              kIsWeb ? const BrowserRelayDialog() : const NetworkProxyDialog(),
        );
        return;
      }
      if (n.action == SettingAction.reading) {
        showReadingSettings(context, () {});
        return;
      }
      if (n.action == SettingAction.speech) {
        await showArticleSpeechSettings(context);
        return;
      }
      if (n.action == SettingAction.aiReplies) {
        await Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => const AiReplySetting()));
        return;
      }
      final route = switch (n.action!) {
        SettingAction.playSpeedSet => RouteId.playSpeedSet,
        SettingAction.extraSetting => RouteId.extraSetting,
        SettingAction.networkProxy ||
        SettingAction.reading ||
        SettingAction.speech ||
        SettingAction.aiReplies => throw StateError(n.id),
        SettingAction.styleSetting => RouteId.styleSetting,
        SettingAction.recommendSetting => RouteId.recommendSetting,
        SettingAction.dynamicsSetting => RouteId.dynamicsSetting,
        SettingAction.playSetting => RouteId.playSetting,
        SettingAction.videoSetting => RouteId.videoSetting,
        SettingAction.loudnessSetting => RouteId.loudnessSetting,
        SettingAction.dmSetting => RouteId.dmSetting,
        SettingAction.fullscreenSetting => RouteId.fullscreenSetting,
        SettingAction.replySetting => RouteId.replySetting,
        SettingAction.aiSetting => RouteId.aiSetting,
        SettingAction.privacySetting => RouteId.privacySetting,
        SettingAction.roamingSetting => RouteId.roamingSetting,
        SettingAction.customRules => RouteId.customRules,
        SettingAction.webdavSetting => RouteId.webdavSetting,
        SettingAction.about => RouteId.about,
        SettingAction.performance => RouteId.performance,
        SettingAction.playbackDiagnostics => RouteId.playbackDiagnostics,
        SettingAction.clearCache => throw StateError(n.id),
      };
      await nav.open(route);
      return;
    }
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr(n.confirm!)),
        content: Text(tr(n.description!)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr('settings.cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr('settings.ok')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await CacheManager.clearLibraryCache(reportErrors: true);
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(tr('settings.done'))));
    }
  }

  String displayValue(ReadKey<Object> key) => key is DoubleKey
      ? key.format(prefs.read(key))
      : prefs.read(key).toString();

  Future<void> edit(ReadKey<Object> key) async {
    final form = GlobalKey<FormState>();
    String draft = displayValue(key);
    Change? change() {
      switch (key) {
        case TextKey k:
          return k.to(draft);
        case IntKey k:
          final v = int.tryParse(draft);
          return v != null && k.valid(v) ? k.to(v) : null;
        case DoubleKey k:
          final v = double.tryParse(draft);
          return v != null && k.valid(v) ? k.to(v) : null;
        default:
          return null;
      }
    }

    final result = await showAppDialog<Change>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr(widget.node.title)),
        content: Form(
          key: form,
          child: TextFormField(
            initialValue: draft,
            autofocus: true,
            decoration: InputDecoration(
              helperText: tr(widget.node.description!),
              helperMaxLines: 3,
            ),
            keyboardType: key is TextKey
                ? TextInputType.text
                : const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
            onChanged: (v) => draft = v,
            validator: (_) => change() == null ? tr('settings.invalid') : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(tr('settings.cancel')),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) Navigator.pop(ctx, change());
            },
            child: Text(tr('settings.ok')),
          ),
        ],
      ),
    );
    if (result != null) await prefs.write(result);
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.node;
    if (!_visible(n)) return const SizedBox.shrink();
    final dependency = n.enabledBy;
    if (dependency == null) return _buildTile(context, n);
    return StreamBuilder(
      stream: prefs.watch(dependency),
      builder: (context, _) {
        final enabled = prefs.read(dependency);
        return AbsorbPointer(
          absorbing: !enabled,
          child: ExcludeFocus(
            excluding: !enabled,
            child: Opacity(
              opacity: enabled ? 1 : .45,
              child: _buildTile(context, n),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTile(BuildContext context, Node n) {
    final key = n.field;
    final subtitle = [
      if (widget.path.isNotEmpty) widget.path,
      if (n.description != null) tr(n.description!),
    ].join('\n');
    return StreamBuilder(
      stream: key == null ? null : prefs.watch(key),
      builder: (context, _) {
        final control = switch (key) {
          AuthorsKey() || SpeedsKey() || RepeatKey() => throw StateError(n.id),
          BoolKey k => Switch(
            value: prefs.read(k),
            onChanged: busy ? null : (v) => run(() => prefs.write(k.to(v))),
          ),
          TextKey() || NumericKey() => ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 85),
            child: Text(
              displayValue(key!),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          BackgroundKey k => StaticPopupMenuButton<ShortsBackgroundMode>(
            enabled: !busy,
            onSelected: (v) => run(() => prefs.write(k.to(v))),
            itemBuilder: (_) => [
              for (final v in ShortsBackgroundMode.values)
                PopupMenuItem(value: v, child: Text(v.label)),
            ],
            child: Text(prefs.read(k).label),
          ),
          null =>
            busy
                ? const CircularProgressIndicator()
                : const Icon(Icons.play_arrow),
        };
        final tile = ListTile(
          leading: Icon(n.icon),
          title: Text(tr(n.title)),
          subtitle: Text(subtitle),
          enabled: !busy,
          onTap: switch (key) {
            BoolKey k => () => run(() => prefs.write(k.to(!prefs.read(k)))),
            TextKey() || NumericKey() => () => run(() => edit(key!)),
            null => () => run(() => execute(n)),
            _ => null,
          },
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (key != null && prefs.modified(key))
                IconButton(
                  tooltip: tr('settings.reset'),
                  icon: const Icon(Icons.restore),
                  onPressed: busy ? null : () => run(() => prefs.reset(key)),
                ),
              control,
            ],
          ),
        );
        if (key is NumericKey &&
            key.min != null &&
            key.max != null &&
            key.max! > key.min!) {
          return Column(
            children: [
              tile,
              SettingsSlider(
                key: ValueKey(n.id),
                value: prefs.read(key).toDouble(),
                min: key.min!.toDouble(),
                max: key.max!.toDouble(),
                divisions: switch (key) {
                  IntKey k => (k.max! - k.min!).toInt(),
                  DoubleKey k => k.divisionsFor(k.min!, k.max!),
                },
                formatValue: key is DoubleKey ? key.format : null,
                onCommit: (v) => run(
                  () => prefs.write(switch (key) {
                    IntKey k => k.to(v.round()),
                    DoubleKey k => k.to(v),
                  }),
                ),
              ),
            ],
          );
        }
        return tile;
      },
    );
  }
}
