import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;

import 'package:pilinarafuture/utils/platform_utils.dart';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:pilinarafuture/services/danmaku/download_queue.dart';
import 'package:pilinarafuture/utils/share_utils.dart';
import 'package:share_plus/share_plus.dart';

class DanmakuArchivePage extends StatelessWidget {
  const DanmakuArchivePage({super.key, this.cid});
  final int? cid;
  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
    future: DanmakuDownloadQueue.ready,
    builder: (_, state) {
      if (state.connectionState == ConnectionState.done && !state.hasError) {
        return _ArchiveContent(cid);
      }
      return Scaffold(
        appBar: AppBar(title: const Text('弹幕管理')),
        body: Center(
          child: Text(
            state.hasError ? '弹幕库初始化失败，请刷新重试' : '等待弹幕库可用。如有其他标签页正在使用，请先关闭该页。',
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
  final queue = DanmakuDownloadQueue.instance!;
  final selected = <int>{};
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
              ShareResultStatus.dismissed => '已取消',
              ShareResultStatus.success => '已分享',
              _ => '已交给系统',
            };
          } else {
            final folder = await FilePicker.pickDirectory(
              dialogTitle: '选择导出目录',
            );
            outcome = '已取消';
            if (folder != null) {
              final dest = File(p.join(folder.toFilePath(), name));
              await dest.create(exclusive: true);
              try {
                await file.openRead().pipe(dest.openWrite());
              } catch (_) {
                await dest.delete();
                rethrow;
              }
              outcome = '已保存';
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
        await showDialog<void>(
          context: context,
          builder: (c) => AlertDialog(
            title: const Text('导出结果'),
            content: SingleChildScrollView(child: Text(results.join('\n'))),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c),
                child: const Text('关闭'),
              ),
            ],
          ),
        );
      }
    }
  }

  Future<void> action(String action, int cid) async {
    switch (action) {
      case '导出':
        await export([cid]);
      case '更新':
        queue.update(cid);
      case '暂停':
        queue.change(cid, 'paused');
      case '取消任务':
        queue.change(cid, 'cancelled');
      case '删除':
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
            title: const Text('删除弹幕归档？'),
            content: Text('将停止 CID $cid 的下载并删除已收集的弹幕。'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: const Text('返回'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(c, true),
                child: const Text('删除'),
              ),
            ],
          ),
        );
        if (confirmed == true) {
          selected.remove(cid);
          queue.remove(cid);
        }
      default:
        queue.change(cid, 'queued');
    }
  }

  Widget list(bool downloaded) {
    final entries = queue.entries
        .where(
          (r) => downloaded
              ? r['count'] != 0 || r['state'] == 'done'
              : r['state'] != 'done' && r['state'] != 'cancelled',
        )
        .toList();
    final focus = entries.indexWhere((r) => r['cid'] == widget.cid);
    if (focus > 0) entries.insert(0, entries.removeAt(focus));
    if (entries.isEmpty)
      return Center(child: Text(downloaded ? '暂无已下载弹幕' : '暂无下载任务'));
    return ListView.builder(
      itemCount: entries.length,
      itemBuilder: (context, index) {
        final r = entries[index], cid = r['cid'] as int, state = r['state'];
        final until = DateTime.fromMillisecondsSinceEpoch(queue.until);
        final status = switch (state) {
          'queued' =>
            queue.activeCid == cid
                ? '下载中'
                : until.difference(DateTime.now()).inSeconds > 2
                ? '冷却至 $until'
                : '排队中',
          'done' => '已完成',
          'login' => '等待登录',
          'paused' => '已暂停',
          'cancelled' => '已取消',
          _ => '下载失败',
        };
        final updated = r['updated'] as int;
        final actions = [
          if (state == 'queued') '暂停' else if (state == 'done') '更新' else '继续',
          if (state != 'done' && state != 'cancelled') '取消任务',
          if (downloaded) '导出',
          '删除',
        ];
        return ListTile(
          selected: cid == widget.cid,
          leading: downloaded
              ? Checkbox(
                  value: selected.contains(cid),
                  onChanged: (_) => setState(() {
                    if (!selected.remove(cid)) selected.add(cid);
                  }),
                )
              : null,
          title: Text([r['title'], if (r['part'] != '') r['part']].join(' · ')),
          subtitle: Text(
            [
              'CID $cid · $status · 已收集 ${r['count']} 条',
              if (r['visited'] != null) '已回溯至 ${r['visited']}',
              if (downloaded)
                '${r['bytes']} 字节弹幕数据 · ${DateTime.fromMillisecondsSinceEpoch(updated)}',
              if (r['error'] != '') r['error'],
            ].join('\n'),
          ),
          trailing: PopupMenuButton<String>(
            onSelected: (v) => action(v, cid),
            itemBuilder: (_) => [
              for (final a in actions) PopupMenuItem(value: a, child: Text(a)),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 2,
    initialIndex:
        queue.entries.any((r) => r['cid'] == widget.cid && r['state'] == 'done')
        ? 1
        : 0,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('弹幕管理'),
        actions: [
          if (selected.isNotEmpty)
            TextButton(
              onPressed: exporting ? null : () => export(selected.toList()),
              child: Text('导出 (${selected.length})'),
            ),
        ],
        bottom: const TabBar(
          tabs: [
            Tab(text: '任务'),
            Tab(text: '已下载'),
          ],
        ),
      ),
      body: ListenableBuilder(
        listenable: queue,
        builder: (_, _) => TabBarView(children: [list(false), list(true)]),
      ),
    ),
  );
}
