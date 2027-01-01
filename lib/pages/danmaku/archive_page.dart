import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/design/menu/popup.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/motion/tabs.dart';
import 'package:pilinarafuture/features/danmaku/domain/catalog.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/services/danmaku/session.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/share_utils.dart';

enum _ArchiveAction {
  resume('pages.danmaku.archive_page.actions_7c969119'),
  refresh('pages.danmaku.archive_page.actions_3055a035'),
  pause('pages.danmaku.archive_page.actions_8d12fc0d'),
  cancel('pages.danmaku.archive_page.actions_537d17f1'),
  export('pages.danmaku.archive_page.actions_76420433'),
  delete('pages.danmaku.archive_page.actions_2f9daa82');

  const _ArchiveAction(this.labelKey);
  final String labelKey;
  String get label => tr(labelKey);
}

class DanmakuArchivePage extends StatelessWidget {
  const DanmakuArchivePage({super.key, this.cid});
  final int? cid;
  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
    future: archiveSession.ready,
    builder: (_, state) {
      if (state.connectionState == ConnectionState.done && !state.hasError) {
        return _ArchiveContent(cid);
      }
      return Scaffold(
        appBar: AppBar(
          title: Text(tr('pages.danmaku.archive_page.text_a08d53b5')),
        ),
        body: Center(
          child: Text(
            state.hasError
                ? tr('pages.danmaku.archive_page.text_5767ec76')
                : tr('pages.danmaku.archive_page.text_b4813215'),
          ),
        ),
      );
    },
  );
}

class _ArchiveContent extends StatefulWidget {
  const _ArchiveContent(this.cid);
  final int? cid;
  @override
  State<_ArchiveContent> createState() => _ArchiveState();
}

class _ArchiveState extends State<_ArchiveContent> {
  final queue = archiveSession.current!;
  final selected = SetSignal(<int>{});
  late ArchiveCatalog catalog;

  @override
  void initState() {
    super.initState();
    catalog = queue.catalog(focus: widget.cid);
    queue.addListener(_refresh);
  }

  void _refresh() {
    final next = queue.catalog(focus: widget.cid);
    if (selected.isNotEmpty) selected.retainAll(next.exportable);
    setState(() => catalog = next);
  }

  @override
  void didUpdateWidget(_ArchiveContent oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.cid != widget.cid) catalog = queue.catalog(focus: widget.cid);
  }

  @override
  void dispose() {
    queue.removeListener(_refresh);
    super.dispose();
  }

  bool exporting = false;

  Future<void> export(List<int> ids) async {
    if (exporting) return;
    setState(() => exporting = true);
    final results = <String>[];
    try {
      for (final cid in ids) {
        Directory? directory;
        try {
          final name = 'danmaku-$cid.xml';
          if (kIsWeb) {
            final (count, bytes) = queue.archive.xmlBytes(cid);
            await FilePicker.saveFile(
              fileName: name,
              bytes: Uint8List.fromList(bytes),
              mimeType: 'application/xml',
            );
            results.add('$cid · $count 条 · 已交给浏览器');
            continue;
          }
          directory = await Directory.systemTemp.createTemp('danmaku-');
          final file = File(p.join(directory.path, name));
          final count = await queue.archive.exportXml(cid, file.path);
          String outcome;
          if (PlatformUtils.isAndroid ||
              PlatformUtils.isIOS ||
              PlatformUtils.isMacOS) {
            final result = await SharePlus.instance.share(
              ShareParams(
                files: [XFile(file.path, mimeType: 'application/xml')],
                sharePositionOrigin: await ShareUtils.sharePositionOrigin,
              ),
            );
            outcome = switch (result.status) {
              ShareResultStatus.dismissed => tr('archive.canceled'),
              ShareResultStatus.success => tr('archive.shared'),
              _ => tr('archive.system'),
            };
          } else {
            final folder = await FilePicker.pickDirectory(
              dialogTitle: tr('archive.directory'),
            );
            outcome = tr('archive.canceled');
            if (folder != null) {
              final dest = File(p.join(folder.toFilePath(), name));
              await dest.create(exclusive: true);
              try {
                await file.openRead().pipe(dest.openWrite());
              } catch (_) {
                await dest.delete();
                rethrow;
              }
              outcome = tr('archive.saved');
            }
          }
          results.add('$cid · $count 条 · $outcome');
        } catch (e) {
          results.add('$cid · 导出失败 · $e');
        } finally {
          await directory?.delete(recursive: true);
        }
      }
    } finally {
      if (mounted) {
        setState(() => exporting = false);
        await showAppDialog<void>(
          context: context,
          builder: (c) => AlertDialog(
            title: Text(tr('pages.danmaku.archive_page.text_1a418b92')),
            content: SingleChildScrollView(child: Text(results.join('\n'))),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c),
                child: Text(tr('pages.danmaku.archive_page.text_3fd47edc')),
              ),
            ],
          ),
        );
      }
    }
  }

  Future<void> action(_ArchiveAction action, int cid) async {
    switch (action) {
      case _ArchiveAction.export:
        await export([cid]);
      case _ArchiveAction.refresh:
        await queue.update(cid);
      case _ArchiveAction.pause:
        await queue.change(cid, .paused);
      case _ArchiveAction.cancel:
        await queue.change(cid, .cancelled);
      case _ArchiveAction.delete:
        final confirmed = await showAppDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
            title: Text(tr('pages.danmaku.archive_page.text_00019153')),
            content: Text(
              tr('pages.danmaku.archive_page.text_c96434a4', [cid]),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: Text(tr('pages.danmaku.archive_page.text_572cf45b')),
              ),
              TextButton(
                onPressed: () => Navigator.pop(c, true),
                child: Text(tr('pages.danmaku.archive_page.text_2f9daa82')),
              ),
            ],
          ),
        );
        if (confirmed == true) {
          await queue.remove(cid);
        }
      case _ArchiveAction.resume:
        await queue.change(cid, .queued);
    }
  }

  Widget list(bool downloaded) {
    final entries = downloaded ? catalog.archives : catalog.tasks;
    final until = catalog.nextRequest;
    if (entries.isEmpty) {
      return Center(
        child: Text(
          downloaded
              ? tr('pages.danmaku.archive_page.text_6fd42bc7')
              : tr('pages.danmaku.archive_page.text_a760b56a'),
        ),
      );
    }
    return ListView.builder(
      itemCount: entries.length,
      itemBuilder: (context, index) {
        final r = entries[index], cid = r.cid, state = r.state;
        final status = switch (state) {
          ArchiveState.queued =>
            catalog.active == cid
                ? tr('pages.danmaku.archive_page.status_e2fc571a')
                : until.difference(DateTime.now()).inSeconds > 2
                ? tr('pages.danmaku.archive_page.status_35d0ad16', [until])
                : tr('pages.danmaku.archive_page.status_d6f766f2'),
          ArchiveState.done => tr('pages.danmaku.archive_page.status_f28461bb'),
          ArchiveState.login => tr(
            'pages.danmaku.archive_page.status_d7f81b49',
          ),
          ArchiveState.paused => tr(
            'pages.danmaku.archive_page.status_eb0c326b',
          ),
          ArchiveState.cancelled => tr(
            'pages.danmaku.archive_page.status_a37778f1',
          ),
          ArchiveState.failed => tr(
            'pages.danmaku.archive_page.status_8a03e35a',
          ),
        };
        final actions = [
          if (state == ArchiveState.queued)
            _ArchiveAction.pause
          else if (r.finished)
            _ArchiveAction.refresh
          else
            _ArchiveAction.resume,
          if (r.runnable) _ArchiveAction.cancel,
          if (downloaded) _ArchiveAction.export,
          _ArchiveAction.delete,
        ];
        return ListTile(
          key: ValueKey(cid),
          selected: cid == widget.cid,
          leading: downloaded
              ? SignalBuilder(
                  builder: (_) => Checkbox(
                    value: selected.contains(cid),
                    onChanged: (_) {
                      if (!selected.remove(cid)) selected.add(cid);
                    },
                  ),
                )
              : null,
          title: Text(r.label),
          subtitle: Text(
            [
              tr('pages.danmaku.archive_page.text_365ac075', [
                cid,
                status,
                r.count,
              ]),
              if (r.lastVisited != null)
                tr('pages.danmaku.archive_page.text_b87423cf', [r.lastVisited]),
              if (downloaded)
                tr('pages.danmaku.archive_page.text_b6b85216', [
                  r.bytes,
                  r.updated,
                ]),
              if (r.error != '') r.error,
            ].join('\n'),
          ),
          trailing: StaticPopupMenuButton<_ArchiveAction>(
            onSelected: (v) => action(v, cid),
            itemBuilder: (_) => [
              for (final a in actions)
                PopupMenuItem(value: a, child: Text(a.label)),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) => AppTabs(
    length: 2,
    initialIndex: catalog.initialIndex,
    child: Scaffold(
      appBar: AppBar(
        title: Text(tr('pages.danmaku.archive_page.text_a08d53b5')),
        actions: [
          SignalBuilder(
            builder: (_) => selected.isEmpty
                ? const SizedBox.shrink()
                : TextButton(
                    onPressed: exporting
                        ? null
                        : () => export(selected.toList()),
                    child: Text(
                      tr('pages.danmaku.archive_page.text_0acfa65d', [
                        selected.length,
                      ]),
                    ),
                  ),
          ),
        ],
        bottom: TabBar(
          tabs: [
            Tab(text: tr('pages.danmaku.archive_page.text_5253040d')),
            Tab(text: tr('pages.danmaku.archive_page.text_e2f12da7')),
          ],
        ),
      ),
      body: TabBarView(children: [list(false), list(true)]),
    ),
  );
}
