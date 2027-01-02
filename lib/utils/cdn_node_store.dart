import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart' show rootBundle;

import 'package:pilinarafuture/domain/in_flight.dart';
import 'package:pilinarafuture/http/browser_ua.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/storage/boxes.dart';
import 'package:pilinarafuture/utils/storage_key.dart';

/// CDN 节点列表（数据源自 CCB 项目，assets 快照保底，可手动刷新）。
/// 结构与上游 cdn.json 一致：{ "地区": ["host", ...] }
abstract final class CdnNodeStore {
  // 上游 region.json 的固定顺序，未知地区排在末尾
  static const regionOrder = [
    '北京',
    '上海',
    '广东',
    '深圳',
    '福建',
    '河北',
    '黑省',
    '河南',
    '湖北',
    '湖南',
    '江苏',
    '江西',
    '辽宁',
    '内蒙',
    '山东',
    '山西',
    '陕西',
    '四川',
    '重庆',
    '天津',
    '新疆',
    '浙江',
    '外建',
    '香港',
    '海外',
  ];

  static const _sources = [
    'https://cdn.jsdelivr.net/gh/Kanda-Akihito-Kun/ccb@main/data/cdn.json',
    'https://gh-proxy.com/https://raw.githubusercontent.com/Kanda-Akihito-Kun/ccb/main/data/cdn.json',
    'https://raw.githubusercontent.com/Kanda-Akihito-Kun/ccb/main/data/cdn.json',
  ];

  static final _directory = CdnDirectory(
    load: _load,
    fetch: _fetch,
    persist: (nodes) => localBoxes.localCache.putAll({
      LocalCacheKey.cdnNodeList: jsonEncode(nodes),
      LocalCacheKey.cdnNodeListTime: DateTime.now().millisecondsSinceEpoch,
    }),
  );

  static CdnNodes? get nodesOrNull => _directory.nodes;

  static DateTime? get updateTime {
    final ts = localBoxes.localCache.get(LocalCacheKey.cdnNodeListTime);
    if (ts is! int || ts.abs() > 8640000000000000) return null;
    return DateTime.fromMillisecondsSinceEpoch(ts);
  }

  static Future<CdnNodes> load() => _directory.read();

  static Future<CdnNodes> _load() async {
    final cached = localBoxes.localCache.get(LocalCacheKey.cdnNodeList);
    if (cached is String) {
      try {
        final nodes = parseNodes(jsonDecode(cached));
        if (nodes != null) return nodes;
      } on FormatException {
        // A truncated cache must not invalidate the bundled directory.
      }
    }
    final raw = await rootBundle.loadString('assets/cdn_nodes.json');
    return parseNodes(jsonDecode(raw))!;
  }

  static Future<String?> refresh() async => await _directory.refresh()
      ? null
      : tr('utils.cdn_node_store.refresh_e5e652c6');

  static Future<CdnNodes?> _fetch() async {
    // Public mirrors do not inherit account or API request interceptors.
    final dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
        responseType: ResponseType.plain,
        headers: {'user-agent': BrowserUa.pc},
      ),
    );
    try {
      for (final url in _sources) {
        try {
          final response = await dio.get<String>(url);
          final next = parseNodes(jsonDecode(response.data!));
          if (next != null) return next;
        } catch (_) {
          continue;
        }
      }
      return null;
    } finally {
      dio.close(force: true);
    }
  }

  /// 解析并校验节点数据，非法条目丢弃；无有效数据返回 null
  static Map<String, List<String>>? parseNodes(dynamic json) {
    if (json is! Map) {
      return null;
    }
    final out = <String, List<String>>{};
    for (final entry in json.entries) {
      final region = entry.key;
      final value = entry.value;
      if (region is! String || region.isEmpty || value is! List) {
        continue;
      }
      final hosts = <String>{
        for (final host in value)
          if (host is String && isValidNodeHost(host)) host,
      };
      if (hosts.isNotEmpty) {
        out[region] = List.unmodifiable(hosts);
      }
    }
    return out.isEmpty ? null : Map.unmodifiable(out);
  }

  static final _hostRegex = RegExp(r'^[\w-]+(?:\.[\w-]+)+$');

  // 远程数据只信任 B 站系媒体域，防上游列表被投毒后重定向流量
  static const _allowedSuffixes = [
    '.bilivideo.com',
    '.bilivideo.cn',
    '.akamaized.net',
  ];

  static bool isValidNodeHost(String host) {
    if (!_hostRegex.hasMatch(host)) {
      return false;
    }
    final lower = host.toLowerCase();
    return _allowedSuffixes.any(lower.endsWith);
  }

  static List<String> sortedRegions(Map<String, List<String>> nodes) {
    int order(String region) {
      final index = regionOrder.indexOf(region);
      return index == -1 ? regionOrder.length : index;
    }

    return nodes.keys.toList()..sort((a, b) => order(a).compareTo(order(b)));
  }

  static String? ispOf(String host) {
    if (host.contains('bcache')) return 'B站自建';
    if (host.contains('gotcha')) return '外建';
    if (host.contains('-ct-')) return '电信';
    if (host.contains('-cu-')) return '联通';
    if (host.contains('-cm-')) return '移动';
    if (host.contains('-cc-')) return '长城宽带';
    if (host.contains('-fx-')) return '方正宽带';
    if (host.contains('-gd-')) return '鹏博士';
    if (host.contains('-se-')) return '世纪互联';
    if (host.contains('-wasu-')) return '华数';
    return null;
  }

  /// 节点短标签，如 cn-sh-ct-01-01.bilivideo.com → 电信 01-01
  static String nodeTitleOf(String host) {
    final label = host.split('.').first;
    final isp = ispOf(host);
    if (isp == null) {
      return label;
    }
    final numbers = RegExp(r'(\d+(?:-\d+)*)$').firstMatch(label)?.group(1);
    return numbers == null ? '$isp $label' : '$isp $numbers';
  }

  /// 反查列表标注，如 上海·电信 01-01；列表未加载或不在列表中返回 null
  static String? labelOf(String host) {
    if (nodesOrNull == null) {
      _directory.preload();
      return null;
    }
    final region = regionOf(host);
    return region == null ? null : '$region·${nodeTitleOf(host)}';
  }

  static String? regionOf(String host) => _directory.regionOf(host);
}

typedef CdnNodes = Map<String, List<String>>;

/// Load and refresh share work independently. A late boot read cannot replace
/// a directory already refreshed, and failures never poison subsequent reads.
final class CdnDirectory {
  CdnDirectory({
    required this.load,
    required this.fetch,
    required this.persist,
  });

  final Future<CdnNodes> Function() load;
  final Future<CdnNodes?> Function() fetch;
  final Future<void> Function(CdnNodes) persist;
  final _reads = InFlight<int, CdnNodes>();
  final _refreshes = InFlight<int, bool>();
  CdnNodes? _nodes;
  CdnNodes? get nodes => _nodes;
  final _regions = <String, String>{};
  String? regionOf(String host) => _regions[host];

  CdnNodes _publish(CdnNodes next) {
    _regions.clear();
    for (final region in next.entries) {
      for (final host in region.value) {
        _regions.putIfAbsent(host, () => region.key);
      }
    }
    return _nodes = next;
  }

  Future<CdnNodes> read() {
    if (_nodes case final current?) return Future.value(current);
    return _reads.run(0, () async {
      try {
        final value = await load();
        return _nodes ?? _publish(value);
      } catch (_) {
        if (_nodes case final current?) return current;
        rethrow;
      }
    });
  }

  Future<void> preload() async {
    try {
      await read();
    } catch (_) {
      // A label can fall back to the host. A later explicit read can retry.
    }
  }

  Future<bool> refresh() => _refreshes.run(0, () async {
    try {
      final next = await fetch();
      if (next == null || next.isEmpty) return false;
      await persist(next);
      _publish(next);
      return true;
    } catch (_) {
      return false;
    }
  });
}
