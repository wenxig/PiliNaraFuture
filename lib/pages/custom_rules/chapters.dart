import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/motion/pages.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/webview/view.dart';
import 'package:pilinarafuture/utils/link_opener.dart';
import 'package:pilinarafuture/utils/rules/rule_engine.dart';
import 'package:pilinarafuture/utils/rules/rule_model.dart';
import 'package:pilinarafuture/utils/utils.dart';

/// 选集：按规则的 chapterRoads / chapterResult 解析，点击后交给内置
/// WebView 或系统播放器（Kazumi 也是「规则只带到播放页」的分工）。
class RuleChaptersPage extends StatefulWidget {
  const RuleChaptersPage({
    super.key,
    required this.rule,
    required this.name,
    required this.url,
  });

  final AnimeRule rule;
  final String name;
  final String url;

  @override
  State<RuleChaptersPage> createState() => _RuleChaptersPageState();
}

class _RuleChaptersPageState extends State<RuleChaptersPage> {
  final List<RuleChapter> _chapters = <RuleChapter>[];
  bool _busy = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final list = await RuleEngine.chapters(widget.rule, widget.url);
      if (!mounted) return;
      setState(() {
        _chapters.addAll(list);
        _busy = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _busy = false;
      });
    }
  }

  bool _isDirect(String u) {
    final lower = u.toLowerCase().split('?').first;
    return lower.endsWith('.mp4') ||
        lower.endsWith('.m3u8') ||
        lower.endsWith('.flv') ||
        lower.endsWith('.mkv') ||
        lower.endsWith('.webm');
  }

  void _open(RuleChapter c) {
    showAppSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                c.name,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.web_outlined),
              title: Text(tr('pages.custom_rules.chapters.text_f166fcfd')),
              onTap: () {
                dismissRoute(ctx);
                openPage<void>(context, (_) => WebviewPage(url: c.url));
              },
            ),
            ListTile(
              leading: const Icon(Icons.copy_outlined),
              title: Text(tr('pages.custom_rules.chapters.text_8e86f9b1')),
              onTap: () {
                dismissRoute(ctx);
                Utils.copyText(c.url);
              },
            ),
            if (_isDirect(c.url))
              ListTile(
                leading: const Icon(Icons.play_arrow_outlined),
                title: Text(tr('pages.custom_rules.chapters.text_ac16b88f')),
                onTap: () {
                  dismissRoute(ctx);
                  LinkOpener.open(c.url);
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SimpleScaffold(
      appBar: AppBar(title: Text(widget.name)),
      body: _busy
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Text(
                tr('pages.custom_rules.chapters.text_7c4070dd', [_error]),
              ),
            )
          : _chapters.isEmpty
          ? Center(
              child: Text(
                tr('pages.custom_rules.chapters.text_a5053cf9'),
                style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
              ),
            )
          : ListView.separated(
              itemCount: _chapters.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final c = _chapters[i];
                return ListTile(
                  leading: const Icon(Icons.play_circle_outline),
                  title: Text(c.name),
                  subtitle: Text(
                    c.url,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 10),
                  ),
                  onTap: () => _open(c),
                );
              },
            ),
    );
  }
}
