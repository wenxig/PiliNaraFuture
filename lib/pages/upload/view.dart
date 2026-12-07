import 'dart:io';

import 'package:pilinarafuture/common/widgets/flutter/list_tile.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/http/creative_upload.dart';
import 'package:pilinarafuture/utils/accounts.dart';
import 'package:pilinarafuture/utils/utils.dart';
import 'package:file_picker/file_picker.dart' show FilePicker;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart' hide ListTile;

/// 投稿到 B 站：选本机影片 → 填信息 → 分片上传并提交创作中心。
class UploadPage extends StatefulWidget {
  const UploadPage({super.key});

  @override
  State<UploadPage> createState() => _UploadPageState();
}

class _UploadPageState extends State<UploadPage> {
  static const Map<int, String> _tids = <int, String>{
    21: '日常',
    124: '鬼畜',
    160: '生活',
    188: '科技数码',
    36: '知识',
    201: '科学科普',
    65: '游戏',
    3: '音乐',
    4: '影视',
    23: '电影',
    47: '动画',
    27: 'MAD·AMV',
    98: '运动',
    229: '汽车',
    176: '汽车生活',
    217: '动物圈',
    11: '电视剧',
  };

  final _title = TextEditingController();
  final _desc = TextEditingController();
  final _tag = TextEditingController();
  final _source = TextEditingController();

  String? _path;
  String? _fileName;
  int _tid = 21;
  int _copyright = 1;
  double _progress = 0;
  bool _busy = false;
  UploadResult? _result;

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    _tag.dispose();
    _source.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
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
      if (res == null || !mounted) return;
      final xf = res.xFile;
      setState(() {
        _path = xf.path;
        _fileName = xf.name;
        _result = null;
        if (_title.text.trim().isEmpty) {
          final n = xf.name;
          _title.text = n.contains('.')
              ? n.substring(0, n.lastIndexOf('.'))
              : n;
        }
      });
    } catch (e) {
      SmartDialog.showToast('选择文件失败：$e');
    }
  }

  Future<void> _start() async {
    if (_path == null || _fileName == null) {
      SmartDialog.showToast('请先选择影片');
      return;
    }
    if (_title.text.trim().isEmpty) {
      SmartDialog.showToast('请填标题');
      return;
    }
    if (_copyright == 2 && _source.text.trim().isEmpty) {
      SmartDialog.showToast('转载请填写来源链接');
      return;
    }
    if (!Accounts.main.isLogin) {
      SmartDialog.showToast('请先登录 B 站账号');
      return;
    }
    setState(() {
      _busy = true;
      _progress = 0;
      _result = null;
    });
    UploadResult res;
    try {
      res = await CreativeUpload.upload(
        filePath: _path!,
        fileName: _fileName!,
        title: _title.text.trim(),
        tid: _tid,
        desc: _desc.text.trim(),
        tag: _tag.text.trim(),
        copyright: _copyright,
        source: _source.text.trim(),
        onProgress: (v) {
          if (mounted) setState(() => _progress = v);
        },
      );
    } catch (e) {
      res = UploadResult(ok: false, message: '投稿失败：$e');
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _result = res;
    });
    if (res.ok && (res.bvid ?? '').isNotEmpty) {
      await Utils.copyText(
        'https://www.bilibili.com/video/${res.bvid}',
        needToast: false,
      );
    }
    SmartDialog.showToast(res.message ?? (res.ok ? '完成' : '失败'));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SimpleScaffold(
      appBar: AppBar(title: const Text('投稿到 B 站')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Text(
            '用当前登录账号上传本机影片到创作中心。分片上传，进度实时显示；'
            '提交后仍需在 B 站完成审核。',
            style: TextStyle(
              fontSize: 12,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          ListTile(
            leading: const Icon(Icons.video_file_outlined),
            title: Text(_fileName ?? '选择影片'),
            subtitle: Text(
              _path ?? 'mp4 / flv / mkv / mov …',
              style: const TextStyle(fontSize: 11),
            ),
            onTap: _busy ? null : _pick,
            trailing: const Icon(Icons.folder_open_outlined, size: 20),
          ),
          const Divider(height: 1),
          TextField(
            controller: _title,
            enabled: !_busy,
            decoration: const InputDecoration(
              labelText: '标题（必填）',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: DropdownButton<int>(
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
                child: DropdownButton<int>(
                  value: _copyright,
                  isExpanded: true,
                  items: const <DropdownMenuItem<int>>[
                    DropdownMenuItem<int>(value: 1, child: Text('自制')),
                    DropdownMenuItem<int>(value: 2, child: Text('转载')),
                  ],
                  onChanged: _busy
                      ? null
                      : (v) => setState(() => _copyright = v ?? 1),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_copyright == 2) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _source,
              enabled: !_busy,
              decoration: const InputDecoration(
                labelText: '转载来源（必填，原视频链接）',
                border: OutlineInputBorder(),
              ),
            ),
          ],
          TextField(
            controller: _desc,
            enabled: !_busy,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: '简介',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _tag,
            enabled: !_busy,
            decoration: const InputDecoration(
              labelText: '标签（逗号分隔）',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 20),
          if (_busy || _progress > 0)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LinearProgressIndicator(value: _progress),
                const SizedBox(height: 6),
                Text(
                  '${(_progress * 100).toStringAsFixed(1)}%',
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _busy ? null : _start,
            icon: const Icon(Icons.cloud_upload_outlined),
            label: const Text('开始投稿'),
          ),
          if (_result != null) ...[
            const SizedBox(height: 20),
            ListTile(
              leading: Icon(
                _result!.ok ? Icons.check_circle_outline : Icons.error_outline,
                color: _result!.ok ? Colors.green : theme.colorScheme.error,
              ),
              title: Text(_result!.message ?? ''),
              subtitle: (_result!.bvid ?? '').isEmpty
                  ? null
                  : Text(
                      '${_result!.bvid} · 链接已复制',
                      style: const TextStyle(fontSize: 12),
                    ),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            '仅使用你自己的登录凭据，不代理、不伪装身份；'
            '未登录时按钮不会执行上传。',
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
