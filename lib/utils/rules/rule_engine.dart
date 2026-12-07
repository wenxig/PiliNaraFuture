import 'package:pilinarafuture/utils/rules/jsonpath_mini.dart';
import 'package:pilinarafuture/utils/rules/rule_http.dart';
import 'package:pilinarafuture/utils/rules/rule_model.dart';
import 'package:pilinarafuture/utils/rules/xpath_mini.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' show parse;

class RuleSearchItem {
  const RuleSearchItem({
    required this.name,
    required this.url,
    required this.source,
    required this.rule,
  });
  final String name;
  final String url;
  final String source;
  final AnimeRule rule;
}

class RuleChapter {
  const RuleChapter({required this.name, required this.url});
  final String name;
  final String url;
}

/// 多源规则执行引擎：把上一版只做「管理」的 Kazumi 规则真正跑起来。
///
/// search()   关键词 → 各规则并发搜索 → 作品列表
/// chapters() 作品页 → 线路/剧集列表
///
/// 只做 HTTP + XPath / 受限 JSONPath 解析，不预置任何站点；
/// 视频嗅探交给内置 WebView 或系统播放器（Kazumi 也是这套分工）。
abstract final class RuleEngine {
  static String _cfgStr(
    Map<String, dynamic> cfg,
    List<String> keys,
    String def,
  ) {
    for (final k in keys) {
      final v = cfg[k];
      if (v != null && v.toString().trim().isNotEmpty) return v.toString();
    }
    return def;
  }

  static Future<List<RuleSearchItem>> search(
    AnimeRule rule,
    String keyword,
  ) async {
    final kw = keyword.trim();
    if (kw.isEmpty) return <RuleSearchItem>[];
    if (rule.searchMode.toLowerCase() == 'api') {
      return _searchApi(rule, kw);
    }
    final rep = await RuleHttp.fetch(
      rule: rule,
      urlTemplate: rule.searchURL,
      keyword: kw,
      usePost: rule.usePost,
    );
    final dom.Document doc = parse(rep.text);
    final List<dom.Node> cards = rule.searchList.trim().isEmpty
        ? <dom.Node>[doc]
        : MiniXPath.elements(doc, rule.searchList);
    final out = <RuleSearchItem>[];
    final seen = <String>{};
    for (final card in cards) {
      final names = rule.searchName.trim().isEmpty
          ? <String>[card.toString()]
          : MiniXPath.values(card, rule.searchName, link: false);
      final urls = rule.searchResult.trim().isEmpty
          ? <String>[]
          : MiniXPath.values(card, rule.searchResult);
      if (names.isEmpty) continue;
      final name = names.first.trim();
      if (name.isEmpty || !seen.add(name)) continue;
      final raw = urls.isNotEmpty ? urls.first : '';
      out.add(
        RuleSearchItem(
          name: name,
          url: RuleHttp.abs(rule.baseURL, raw),
          source: rule.name,
          rule: rule,
        ),
      );
    }
    return out;
  }

  static Future<List<RuleSearchItem>> _searchApi(
    AnimeRule rule,
    String keyword,
  ) async {
    final cfg = rule.searchApiConfig;
    final url = _cfgStr(cfg, const [
      'url',
      'searchUrl',
      'searchURL',
    ], rule.searchURL);
    final rep = await RuleHttp.fetch(
      rule: rule,
      urlTemplate: url,
      keyword: keyword,
      usePost: rule.usePost,
    );
    final listPath = _cfgStr(cfg, const [
      'list',
      'listPath',
      'resultPath',
    ], r'$.data.list');
    final items = MiniJsonPath.flatten(
      MiniJsonPath.eval(rep.json, listPath),
    );
    final namePath = _cfgStr(cfg, const [
      'name',
      'title',
      'namePath',
    ], r'$.title');
    final urlPath = _cfgStr(cfg, const ['result', 'url', 'urlPath'], r'$.url');
    final out = <RuleSearchItem>[];
    final seen = <String>{};
    for (final it in items) {
      final name = MiniJsonPath.first(it, namePath).trim();
      if (name.isEmpty || !seen.add(name)) continue;
      final raw = MiniJsonPath.first(it, urlPath);
      out.add(
        RuleSearchItem(
          name: name,
          url: RuleHttp.abs(
            rule.baseURL,
            _cfgStr(cfg, const ['detailPrefix'], '') + raw,
          ),
          source: rule.name,
          rule: rule,
        ),
      );
    }
    return out;
  }

  static Future<List<RuleChapter>> chapters(
    AnimeRule rule,
    String pageUrl, {
    String keyword = '',
  }) async {
    if (pageUrl.isEmpty) return <RuleChapter>[];
    if (rule.chapterMode.toLowerCase() == 'api') {
      return _chaptersApi(rule, pageUrl, keyword);
    }
    final rep = await RuleHttp.fetch(
      rule: rule,
      urlTemplate: pageUrl,
      keyword: keyword,
    );
    final dom.Document doc = parse(rep.text);
    final List<dom.Node> roads = rule.chapterRoads.trim().isEmpty
        ? <dom.Node>[doc]
        : MiniXPath.elements(doc, rule.chapterRoads);
    final out = <RuleChapter>[];
    final seen = <String>{};
    for (final road in roads) {
      final urls = rule.chapterResult.trim().isEmpty
          ? <String>[]
          : MiniXPath.values(road, rule.chapterResult);
      final names = rule.chapterName.trim().isEmpty
          ? <String>[]
          : MiniXPath.values(road, rule.chapterName, link: false);
      for (var i = 0; i < urls.length; i++) {
        final link = RuleHttp.abs(rule.baseURL, urls[i]);
        if (link.isEmpty || !seen.add(link)) continue;
        final label = i < names.length ? names[i].trim() : '第 ${i + 1} 集';
        out.add(
          RuleChapter(name: label.isEmpty ? '第 ${i + 1} 集' : label, url: link),
        );
      }
    }
    return out;
  }

  static Future<List<RuleChapter>> _chaptersApi(
    AnimeRule rule,
    String pageUrl,
    String keyword,
  ) async {
    final cfg = rule.chapterApiConfig;
    final url = _cfgStr(cfg, const ['url', 'chapterUrl'], pageUrl);
    final rep = await RuleHttp.fetch(
      rule: rule,
      urlTemplate: url,
      keyword: keyword,
    );
    final listPath = _cfgStr(cfg, const ['list', 'listPath'], r'$.data.list');
    final items = MiniJsonPath.flatten(MiniJsonPath.eval(rep.json, listPath));
    final namePath = _cfgStr(cfg, const ['name', 'title'], r'$.title');
    final urlPath = _cfgStr(cfg, const ['result', 'url'], r'$.url');
    final out = <RuleChapter>[];
    final seen = <String>{};
    for (final it in items) {
      final link = RuleHttp.abs(rule.baseURL, MiniJsonPath.first(it, urlPath));
      if (link.isEmpty || !seen.add(link)) continue;
      final n = MiniJsonPath.first(it, namePath).trim();
      out.add(
        RuleChapter(name: n.isEmpty ? '第 ${out.length + 1} 集' : n, url: link),
      );
    }
    return out;
  }
}
