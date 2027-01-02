import 'package:file_picker/file_picker.dart' show FilePicker, PlatformFile;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/design/confirm_dialog.dart';
import 'package:pilinarafuture/design/list_tile.dart';
import 'package:pilinarafuture/design/menu/popup.dart';
import 'package:pilinarafuture/design/motion/disclosure.dart';
import 'package:pilinarafuture/design/motion/size.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/uploads/application/session.dart';
import 'package:pilinarafuture/features/uploads/domain/submission.dart';
import 'package:pilinarafuture/features/uploads/presentation/activity.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/runtime/feature_scope.dart';

/// 投稿到 B 站：选本机影片 → 填信息 → 分片上传并提交创作中心。
class UploadPage extends StatefulWidget {
  const UploadPage({super.key});

  @override
  State<UploadPage> createState() => _UploadPageState();
}

class _UploadPageState extends State<UploadPage> {
  static Map<int, String> get _tids => <int, String>{
    21: tr('upload.category.21'),
    124: tr('upload.category.124'),
    160: tr('upload.category.160'),
    188: tr('upload.category.188'),
    36: tr('upload.category.36'),
    201: tr('upload.category.201'),
    65: tr('upload.category.65'),
    3: tr('upload.category.3'),
    4: tr('upload.category.4'),
    23: tr('upload.category.23'),
    47: tr('upload.category.47'),
    27: 'MAD·AMV',
    98: tr('upload.category.98'),
    229: tr('upload.category.229'),
    176: tr('upload.category.176'),
    217: tr('upload.category.217'),
    11: tr('upload.category.11'),
  };

  final _title = TextEditingController();
  final _desc = TextEditingController();
  final _tag = TextEditingController();
  final _source = TextEditingController();

  PlatformFile? _file;
  int _tid = 21;
  int _copyright = 1;
  final _owner = activeAccounts.captureMain();
  bool _busy = false;
  UploadJob? _job;
  bool _copied = false;
  bool get _current => mounted && _owner.current;

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    _tag.dispose();
    _source.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    if (!_current || _busy) return;
    setState(() => _busy = true);
    try {
      final res = await FilePicker.pickFile(
        type: .custom,
        allowedExtensions: <String>[
          'mp4',
          'flv',
          'mkv',
          'avi',
          'mov',
          'webm',
          'm4v',
          'ts',
        ],
      );
      if (res == null || !_current) return;
      setState(() {
        _file = res;
        _job = null;
        if (_title.text.trim().isEmpty) {
          final n = res.name;
          _title.text = n.contains('.')
              ? n.substring(0, n.lastIndexOf('.'))
              : n;
        }
      });
    } catch (_) {
      if (_current) {
        SmartDialog.showToast(tr('pages.upload.view.showtoast_a9dab7aa'));
      }
    } finally {
      if (_current) setState(() => _busy = false);
    }
  }

  Future<void> _start() async {
    if (!_current || _busy) return;
    final file = _file;
    if (file == null) {
      SmartDialog.showToast(tr('pages.upload.view.showtoast_7219601a'));
      return;
    }
    if (_title.text.trim().isEmpty) {
      SmartDialog.showToast(tr('pages.upload.view.showtoast_1ef74844'));
      return;
    }
    if (_copyright == 2 && _source.text.trim().isEmpty) {
      SmartDialog.showToast(tr('pages.upload.view.showtoast_6d418413'));
      return;
    }
    if (!_owner.account.isLogin) {
      SmartDialog.showToast(tr('pages.upload.view.showtoast_da0f191d'));
      return;
    }
    final uploads = context.readFeature<VideoUploads>();
    setState(() => _busy = true);
    try {
      if (_job?.result.peek()?.status == UploadStatus.uncertain) {
        final proceed = await showConfirmDialog(
          context: context,
          title: Text(tr('upload.retryTitle')),
          content: Text(tr('upload.uncertain')),
        );
        if (!proceed || !_current) return;
      }
      final job = uploads.start(
        VideoSubmission(
          file: (
            name: file.name,
            length: file.length,
            open: file.readAsByteStream,
          ),
          title: _title.text.trim(),
          tid: _tid,
          desc: _desc.text.trim(),
          tag: _tag.text.trim(),
          copyright: _copyright,
          source: _source.text.trim(),
        ),
      );
      setState(() {
        _job = job;
        _copied = false;
      });
      final result = await job.done;
      if (!_current) return;
      if (result.ok && (result.bvid ?? '').isNotEmpty) {
        _copied = await copyVideoLink(result.bvid!, automatic: true);
      }
      if (_current && result.message != null) {
        SmartDialog.showToast(result.message!);
      }
    } finally {
      if (_current) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final uploads = context.watchFeature<VideoUploads>();
    return SimpleScaffold(
      appBar: AppBar(title: Text(tr('pages.upload.view.text_b8109e80'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Text(
            tr('pages.upload.view.text_e0fd1d34'),
            style: TextStyle(
              fontSize: 12,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          AppListTile(
            leading: const Icon(Icons.video_file_outlined),
            title: Text(_file?.name ?? tr('pages.upload.view.text_4b616fc9')),
            subtitle: Text(
              _file?.path ?? tr('pages.upload.view.text_87449d99'),
              style: const TextStyle(fontSize: 11),
            ),
            onTap: _busy ? null : _pick,
            trailing: const Icon(Icons.folder_open_outlined, size: 20),
          ),
          const Divider(height: 1),
          TextField(
            controller: _title,
            enabled: !_busy,
            decoration: InputDecoration(
              labelText: tr('pages.upload.view.labeltext_9cf8e863'),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: MorphDropdown<int>(
                  value: _tid,
                  isExpanded: true,
                  items: <DropdownMenuItem<int>>[
                    for (final e in _tids.entries)
                      DropdownMenuItem<int>(value: e.key, child: Text(e.value)),
                  ],
                  onChanged: _busy
                      ? null
                      : (v) => setState(() => _tid = v ?? 21),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: MorphDropdown<int>(
                  value: _copyright,
                  isExpanded: true,
                  items: <DropdownMenuItem<int>>[
                    DropdownMenuItem<int>(
                      value: 1,
                      child: Text(tr('pages.upload.view.text_b7fdc82c')),
                    ),
                    DropdownMenuItem<int>(
                      value: 2,
                      child: Text(tr('pages.upload.view.text_f11331ce')),
                    ),
                  ],
                  onChanged: _busy
                      ? null
                      : (v) => setState(() => _copyright = v ?? 1),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ListMorph(
            open: _copyright == 2,
            child: Column(
              children: [
                const SizedBox(height: 12),
                TextField(
                  controller: _source,
                  enabled: !_busy,
                  decoration: InputDecoration(
                    labelText: tr('pages.upload.view.labeltext_8d5436e8'),
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
          TextField(
            controller: _desc,
            enabled: !_busy,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: tr('pages.upload.view.labeltext_8131eafd'),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _tag,
            enabled: !_busy,
            decoration: InputDecoration(
              labelText: tr('pages.upload.view.labeltext_34544a92'),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 20),
          SignalBuilder(
            builder: (_) {
              final jobs = uploads.jobs.value;
              final previous = <UploadJob>[];
              final visible = <UploadJob>[];
              for (final job in jobs) {
                if (job.result.value == null || identical(_job, job)) {
                  visible.add(job);
                } else {
                  previous.add(job);
                }
              }
              Widget activity(UploadJob job) => UploadActivity(
                key: ObjectKey(job),
                uploads: uploads,
                job: job,
                copied: identical(_job, job) && _copied,
              );
              return MotionSize(
                alignment: Alignment.topCenter,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ...visible.map(activity),
                    if (previous.isNotEmpty)
                      MorphExpansionTile(
                        title: Text(tr('upload.recent', [previous.length])),
                        children: previous.map(activity).toList(),
                      ),
                  ],
                ),
              );
            },
          ),
          FilledButton.icon(
            onPressed: _busy ? null : _start,
            icon: const Icon(Icons.cloud_upload_outlined),
            label: Text(tr('pages.upload.view.text_25624231')),
          ),
          const SizedBox(height: 8),
          Text(
            tr('pages.upload.view.text_27fc3454'),
            style: TextStyle(
              fontSize: 11,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
