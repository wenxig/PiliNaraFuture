import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/shorts_background_mode.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/utils/cache_manager.dart';
import 'package:pilinarafuture/utils/storage.dart';

Iterable<(Node, String)> catalogEntries([List<Node> roots = categories]) sync* {
  final stack = [for (final n in roots.reversed) (n, '')];
  while (stack.isNotEmpty) {
    final (n, path) = stack.removeLast();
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
  const CatalogPage({super.key, this.group});
  final Node? group;
  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  String query = '';
  bool modified = false;
  @override
  Widget build(BuildContext context) {
    final roots = widget.group?.children ?? categories;
    return Scaffold(
      appBar: AppBar(title: Text(tr(widget.group?.title ?? 'settings.all'))),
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
                stream: GStorage.setting.watch(),
                builder: (context, _) {
                  if (query.isNotEmpty || modified) {
                    final results = catalogEntries(roots).where((entry) {
                      final (n, path) = entry;
                      if (modified &&
                          (n.field == null || !prefs.modified(n.field!)))
                        return false;
                      return [
                        path,
                        tr(n.title),
                        if (n.description != null) tr(n.description!),
                        if (n.field is BackgroundKey)
                          ...ShortsBackgroundMode.values.map((e) => e.label),
                      ].join(' ').toLowerCase().contains(query);
                    }).toList();
                    if (results.isEmpty)
                      return Center(child: Text(tr('settings.empty')));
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
                          for (final c in n.children) CatalogTile(node: c),
                        ];
                        if (rows.length <= 2)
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
                        return ExpansionTile(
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
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(tr('settings.error'))));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> execute(Node n) async {
    final confirmed = await showDialog<bool>(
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
    switch (n.action!) {
      case SettingAction.clearCache:
        await CacheManager.clearLibraryCache(reportErrors: true);
    }
    if (mounted)
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(tr('settings.done'))));
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.node;
    final key = n.field;
    final subtitle = [
      if (widget.path.isNotEmpty) widget.path,
      if (n.description != null) tr(n.description!),
    ].join('\n');
    return StreamBuilder(
      stream: GStorage.setting.watch(key: key?.address),
      builder: (context, _) {
        final control = switch (key) {
          BoolKey k => Switch(
            value: prefs.read(k),
            onChanged: busy ? null : (v) => run(() => prefs.write(k.to(v))),
          ),
          BackgroundKey k => PopupMenuButton<ShortsBackgroundMode>(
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
        return ListTile(
          leading: Icon(n.icon),
          title: Text(tr(n.title)),
          subtitle: Text(subtitle),
          enabled: !busy,
          onTap: switch (key) {
            BoolKey k => () => run(() => prefs.write(k.to(!prefs.read(k)))),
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
      },
    );
  }
}
