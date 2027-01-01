import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/menu/popup.dart';
import 'package:pilinarafuture/design/motion/disclosure.dart';
import 'package:pilinarafuture/design/motion/entry.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/motion/size.dart';
import 'package:pilinarafuture/design/motion/tokens.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/shorts_background_mode.dart';
import 'package:pilinarafuture/pages/article/listen/settings_view.dart';
import 'package:pilinarafuture/pages/setting/models/style_settings.dart'
    show showReadingSettings;
import 'package:pilinarafuture/pages/setting/pages/ai_reply_setting.dart';
import 'package:pilinarafuture/pages/setting/widgets/browser_relay_dialog.dart';
import 'package:pilinarafuture/pages/setting/widgets/network_proxy_dialog.dart';
import 'package:pilinarafuture/pages/setting/widgets/settings_slider.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/settings/catalog_index.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/utils/cache_manager.dart';

class CatalogPage extends StatefulWidget {
  const CatalogPage({super.key, this.group, this.embedded = false});
  final Node? group;
  final bool embedded;
  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  final _input = TextEditingController();
  late List<Node> _roots;
  SettingsIndex<SettingRoute>? _index;
  List<SettingRoute>? _matches;
  VoidCallback? _stop;
  bool _modified = false;

  @override
  void initState() {
    super.initState();
    _configure();
  }

  void _configure() {
    _roots = (widget.group?.children ?? categories)
        .where(visibleSetting)
        .toList(growable: false);
    _index = null;
    _filter();
  }

  @override
  void didUpdateWidget(CatalogPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.group != oldWidget.group) _configure();
  }

  @override
  void dispose() {
    _stop?.call();
    _input.dispose();
    super.dispose();
  }

  SettingsIndex<SettingRoute> _buildIndex() {
    final index = SettingsIndex<SettingRoute>();
    for (final item in catalogEntries(_roots)) {
      index.add(item, item.title, item.hints);
    }
    return index;
  }

  /// Browsing and plain search never subscribe to unrelated writes. The
  /// modified filter watches only membership of rows that match this query.
  void _filter() {
    _stop?.call();
    _stop = null;
    final query = _input.text.trim();
    if (query.isEmpty && !_modified) {
      _matches = null;
      return;
    }
    final candidates = (_index ??= _buildIndex()).matching(query);
    if (!_modified) {
      _matches = candidates;
      return;
    }
    final fields = {
      for (final key in candidates.map((entry) => entry.$1.field).nonNulls)
        key: prefs.modified(key),
    };
    void apply() {
      _matches = [
        for (final entry in candidates)
          if (fields[entry.$1.field] == true) entry,
      ];
    }

    apply();
    void sync(ReadKey<Object> key) {
      final present = prefs.modified(key);
      if (fields[key] == present) return;
      fields[key] = present;
      setState(apply);
    }

    _stop = prefs.observe({
      for (final key in fields.keys) key: () => sync(key),
    }, includePresence: true);
  }

  Widget _search(BuildContext context) {
    final input = TextField(
      controller: _input,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        prefixIcon: const Icon(Icons.search),
        hintText: tr('pages.settings_search.view.hinttext_44ce7ae9'),
        suffixIcon: _input.text.isEmpty
            ? null
            : IconButton(
                tooltip: MaterialLocalizations.of(context).deleteButtonTooltip,
                icon: const Icon(Icons.clear),
                onPressed: () {
                  _input.clear();
                  setState(_filter);
                },
              ),
      ),
      onChanged: (_) => setState(_filter),
    );
    final filter = FilterChip(
      label: Text(tr('settings.changed')),
      selected: _modified,
      onSelected: (next) => setState(() {
        _modified = next;
        _filter();
      }),
    );
    return Padding(
      padding: const .symmetric(horizontal: 16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth <
              150 + MediaQuery.textScalerOf(context).scale(112)) {
            return Column(crossAxisAlignment: .end, children: [input, filter]);
          }
          return Row(
            children: [
              Expanded(child: input),
              const SizedBox(width: 8),
              filter,
            ],
          );
        },
      ),
    );
  }

  Widget _root(BuildContext context, int i) {
    final n = _roots[i];
    if (n.children.isEmpty) return CatalogTile(key: ValueKey(n.id), node: n);
    if (widget.group != null &&
        n.children.length <= 5 &&
        n.children.every((e) => e.children.isEmpty)) {
      final rows = [
        for (final c in n.children.where(visibleSetting)) CatalogTile(node: c),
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
            .where(visibleSetting)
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
  }

  Widget _items() {
    final results = _matches;
    if (results == null) {
      return ListView.builder(
        key: PageStorageKey(('catalog', widget.group?.id)),
        itemCount: _roots.length,
        itemBuilder: _root,
      );
    }
    if (results.isEmpty) {
      return Center(child: EntryFade(child: Text(tr('settings.empty'))));
    }
    return EntryFade(
      child: ListView.builder(
        primary: false,
        key: ValueKey(_modified),
        itemCount: results.length,
        itemBuilder: (_, index) {
          final (node, path) = results[index];
          return CatalogTile(key: ValueKey(node.id), node: node, path: path);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final group = widget.group;
    final single = group != null && group.children.isEmpty;
    return Scaffold(
      appBar: widget.embedded
          ? null
          : AppBar(
              title: Text(
                tr(single ? 'settings.all' : group?.title ?? 'settings.all'),
              ),
            ),
      body: SafeArea(
        child: single
            ? ListView(children: [CatalogTile(node: group)])
            : Column(
                children: [
                  _search(context),
                  Expanded(child: _items()),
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
  VoidCallback? _stop;

  void _bind() {
    _stop?.call();
    final node = widget.node;
    final field = node.field;
    final dependency = node.enabledBy;
    if (field == null && dependency == null) {
      _stop = null;
      return;
    }
    void redraw() => setState(() {});
    _stop = prefs.observe({
      ?field: redraw,
      ?dependency: redraw,
    }, includePresence: true);
  }

  @override
  void initState() {
    super.initState();
    _bind();
  }

  @override
  void didUpdateWidget(CatalogTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.node != widget.node) _bind();
  }

  @override
  void dispose() {
    _stop?.call();
    super.dispose();
  }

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
      await nav.open<void>(route);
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
            onPressed: () => dismissRoute(ctx),
            child: Text(tr('settings.cancel')),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) finishRoute(ctx, change());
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
    if (!visibleSetting(n)) return const SizedBox.shrink();
    final dependency = n.enabledBy;
    final child = _buildTile(context, n);
    if (dependency == null) return child;
    final enabled = prefs.read(dependency);
    return Semantics(
      enabled: enabled,
      child: AbsorbPointer(
        absorbing: !enabled,
        child: ExcludeFocus(
          excluding: !enabled,
          child: AnimatedOpacity(
            opacity: enabled ? 1 : .45,
            duration: AppMotion.duration(context, AppMotion.feedback),
            child: child,
          ),
        ),
      ),
    );
  }

  Widget _buildTile(BuildContext context, Node n) {
    final key = n.field;
    final subtitle = [
      if (widget.path.isNotEmpty) widget.path,
      if (n.description != null) tr(n.description!),
    ].join('\n');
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
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 112),
          child: Text(
            prefs.read(k).label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
      null =>
        busy ? const CircularProgressIndicator() : const Icon(Icons.play_arrow),
    };
    final title = Text(tr(n.title));
    final help = subtitle.isEmpty ? null : Text(subtitle);
    final controls = Wrap(
      alignment: WrapAlignment.end,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (key != null && prefs.modified(key))
          IconButton(
            tooltip: tr('settings.reset'),
            icon: const Icon(Icons.restore),
            onPressed: busy ? null : () => run(() => prefs.reset(key)),
          ),
        control,
      ],
    );
    final tile = LayoutBuilder(
      builder: (context, box) {
        final scale = MediaQuery.textScalerOf(context);
        final compact =
            key != null &&
            (box.maxWidth < 310 || box.maxWidth < 154 + scale.scale(130));
        final footer = compact
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [?help, controls],
              )
            : help;
        return ListTile(
          leading: n.icon == null ? null : Icon(n.icon),
          title: title,
          subtitle: footer,
          enabled: !busy,
          onTap: switch (key) {
            BoolKey k => () => run(() => prefs.write(k.to(!prefs.read(k)))),
            TextKey() || NumericKey() => () => run(() => edit(key!)),
            null => () => run(() => execute(n)),
            _ => null,
          },
          trailing: compact
              ? null
              : MotionSize(alignment: .centerRight, child: controls),
        );
      },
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
  }
}
