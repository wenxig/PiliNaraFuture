import 'dart:convert';

/// Kazumi 自定义规则模型（JSON 兼容）。
///
/// 字段对齐 Kazumi / KazumiRules：
/// api / type / name / version / muliSources / useWebview /
/// useNativePlayer / usePost / useLegacyParser / adBlocker /
/// userAgent / baseURL / searchURL / referer /
/// searchMode / chapterMode / searchApiConfig / chapterApiConfig /
/// antiCrawlerConfig，以及 XPath 规则字段 searchList / searchName /
/// searchResult / chapterRoads / chapterName / chapterResult。
///
/// `muliSources` 沿用上游的拼写（不是 multiSources），保持导入兼容。
class AnimeRule {
  // 0.2.0-beta：对齐 KazumiRules 官方仓库的 API Level 5
  // （POST / Referer / Legacy Parser / HLS 广告过滤字段都能存下来）。
  // 执行引擎按字段渐进支持，不再把 api 2~5 的规则全判成「需要更新客户端」。
  static const int apiLevel = 5;

  final String api;
  final String type;
  final String name;
  final String version;
  final bool muliSources;
  final bool useWebview;
  final bool useNativePlayer;
  final bool usePost;
  final bool useLegacyParser;
  final bool adBlocker;
  final String userAgent;
  final String baseURL;
  final String searchURL;
  final String referer;
  final String searchMode;
  final String chapterMode;
  final Map<String, dynamic> searchApiConfig;
  final Map<String, dynamic> chapterApiConfig;
  final Map<String, dynamic> antiCrawlerConfig;
  final String searchList;
  final String searchName;
  final String searchResult;
  final String chapterRoads;
  final String chapterName;
  final String chapterResult;

  const AnimeRule({
    this.api = '1',
    this.type = 'anime',
    this.name = '',
    this.version = '',
    this.muliSources = true,
    this.useWebview = true,
    this.useNativePlayer = true,
    this.usePost = false,
    this.useLegacyParser = false,
    this.adBlocker = false,
    this.userAgent = '',
    this.baseURL = '',
    this.searchURL = '',
    this.referer = '',
    this.searchMode = 'xpath',
    this.chapterMode = 'xpath',
    this.searchApiConfig = const {},
    this.chapterApiConfig = const {},
    this.antiCrawlerConfig = const {},
    this.searchList = '',
    this.searchName = '',
    this.searchResult = '',
    this.chapterRoads = '',
    this.chapterName = '',
    this.chapterResult = '',
  });

  static String _s(Map<String, dynamic> m, String k) => (m[k] ?? '').toString();

  static bool _b(Map<String, dynamic> m, String k, [bool def = false]) {
    final v = m[k];
    if (v is bool) return v;
    if (v is num) return v != 0;
    if (v is String) return v.toLowerCase() == 'true' || v == '1';
    return def;
  }

  static Map<String, dynamic> _m(Map<String, dynamic> m, String k) {
    final v = m[k];
    if (v is Map) return Map<String, dynamic>.from(v);
    if (v is String && v.trim().startsWith('{')) {
      try {
        final d = jsonDecode(v);
        if (d is Map) return Map<String, dynamic>.from(d);
      } catch (_) {}
    }
    return <String, dynamic>{};
  }

  factory AnimeRule.fromMap(Map<String, dynamic> m) => AnimeRule(
    api: _s(m, 'api').isEmpty ? '1' : _s(m, 'api'),
    type: _s(m, 'type').isEmpty ? 'anime' : _s(m, 'type'),
    name: _s(m, 'name'),
    version: _s(m, 'version'),
    muliSources: _b(m, 'muliSources', true),
    useWebview: _b(m, 'useWebview', true),
    useNativePlayer: _b(m, 'useNativePlayer', true),
    usePost: _b(m, 'usePost'),
    useLegacyParser: _b(m, 'useLegacyParser'),
    adBlocker: _b(m, 'adBlocker'),
    userAgent: _s(m, 'userAgent'),
    baseURL: _s(m, 'baseURL'),
    searchURL: _s(m, 'searchURL'),
    referer: _s(m, 'referer'),
    searchMode: _s(m, 'searchMode').isEmpty ? 'xpath' : _s(m, 'searchMode'),
    chapterMode: _s(m, 'chapterMode').isEmpty ? 'xpath' : _s(m, 'chapterMode'),
    searchApiConfig: _m(m, 'searchApiConfig'),
    chapterApiConfig: _m(m, 'chapterApiConfig'),
    antiCrawlerConfig: _m(m, 'antiCrawlerConfig'),
    searchList: _s(m, 'searchList'),
    searchName: _s(m, 'searchName'),
    searchResult: _s(m, 'searchResult'),
    chapterRoads: _s(m, 'chapterRoads'),
    chapterName: _s(m, 'chapterName'),
    chapterResult: _s(m, 'chapterResult'),
  );

  bool get requiresNewerClient => (int.tryParse(api) ?? 1) > apiLevel;

  Map<String, dynamic> toMap() => {
    'api': api,
    'type': type,
    'name': name,
    'version': version,
    'muliSources': muliSources,
    'useWebview': useWebview,
    'useNativePlayer': useNativePlayer,
    'usePost': usePost,
    'useLegacyParser': useLegacyParser,
    'adBlocker': adBlocker,
    'userAgent': userAgent,
    'baseURL': baseURL,
    'searchURL': searchURL,
    'referer': referer,
    'searchMode': searchMode,
    'chapterMode': chapterMode,
    'searchApiConfig': searchApiConfig,
    'chapterApiConfig': chapterApiConfig,
    'antiCrawlerConfig': antiCrawlerConfig,
    'searchList': searchList,
    'searchName': searchName,
    'searchResult': searchResult,
    'chapterRoads': chapterRoads,
    'chapterName': chapterName,
    'chapterResult': chapterResult,
  };
}
