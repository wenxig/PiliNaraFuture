import 'package:pilinarafuture/settings/settings.dart';

import 'dart:convert';

import 'package:pilinarafuture/utils/rules/rule_model.dart';
import 'package:pilinarafuture/utils/rules/rule_repo.dart';
import 'package:dio/dio.dart';

/// 内置 Kazumi 规则仓库（Predidit/KazumiRules，MIT）。
///
/// 0.2.0-beta：不再要求用户自己找规则 JSON。首次打开「自定义规则源」
/// 且本地一条规则都没有时，自动从 Kazumi 官方规则托管仓库同步一次；
/// 之后可随时手动刷新。同步来的规则走原有 RuleRepo / 规则引擎，
/// 与手工导入的格式完全一致，按 name 去重合并，不覆盖用户改过的同名项。
///
/// 内置的是**官方规则仓库的同步通道**，不是把站点清单写死在安装包里：
/// 和 Kazumi 客户端自己的「规则仓库」页面同一数据源，规则由仓库动态返回。
abstract final class KazumiBuiltin {
  static const String repo = 'Predidit/KazumiRules';
  static const String baseRaw =
      'https://raw.githubusercontent.com/Predidit/KazumiRules/main/';

  /// 主地址 + 镜像 + 备用索引名，逐个尝试。
  static const List<String> indexUrls = <String>[
    'https://raw.githubusercontent.com/Predidit/KazumiRules/main/index.json',
    'https://gh-proxy.org/https://raw.githubusercontent.com/Predidit/KazumiRules/main/index.json',
    'https://raw.githubusercontent.com/Predidit/KazumiRules/main/rules.json',
  ];

  static const String triedKey = 'kazumiBuiltinTried';

  static bool get tried => prefs.stored(K.kazumiBuiltinTried) ?? false;

  static Future<void> markTried() => prefs.write(K.kazumiBuiltinTried.to(true));

  /// 同步一次，返回新增规则数（可能为 0）。
  static Future<int> sync() async {
    final dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 15),
      ),
    );

    try {
      List<dynamic> items = <dynamic>[];
      Object? lastError;
      for (final url in indexUrls) {
        try {
          final res = await dio.get(url);
          final dynamic raw = res.data;
          final dynamic decoded = raw is String ? jsonDecode(raw) : raw;
          items = _extract(decoded);
          if (items.isNotEmpty) break;
        } catch (e) {
          lastError = e;
        }
      }
      if (items.isEmpty) {
        throw StateError('无法读取 Kazumi 规则仓库索引：${lastError ?? '空数据'}');
      }

      final maps = <Map<String, dynamic>>[];
      Future<Map<String, dynamic>?> fetchRule(dynamic item) async {
        if (item is Map && item.containsKey('baseURL')) {
          return Map<String, dynamic>.from(item);
        }
        final file = item is String
            ? item
            : item is Map && item['name'] is String
            ? "${item['name']}.json"
            : '';
        if (file.isEmpty || file.contains('/')) return null;
        try {
          final response = await dio.get(
            '$baseRaw${Uri.encodeComponent(file)}',
          );
          final data = response.data is String
              ? jsonDecode(response.data)
              : response.data;
          return data is Map ? Map<String, dynamic>.from(data) : null;
        } on DioException {
          return null;
        }
      }

      for (var i = 0; i < items.length; i += 6) {
        final batch = await Future.wait(items.skip(i).take(6).map(fetchRule));
        maps.addAll(batch.nonNulls);
      }
      if (maps.isEmpty) {
        throw StateError('规则仓库索引里没有可解析的规则');
      }

      final current = RuleRepo.all();
      final merged = <String, AnimeRule>{
        for (final r in current) r.name: r,
      };
      for (final m in maps) {
        final r = AnimeRule.fromMap(m);
        if (r.name.trim().isEmpty || r.requiresNewerClient) continue;
        if (r.baseURL.isNotEmpty) merged.putIfAbsent(r.name, () => r);
      }
      await RuleRepo.save(merged.values.map((e) => e.toMap()).toList());
      await markTried();
      return merged.length - current.length;
    } finally {
      dio.close();
    }
  }

  /// 兼容数组 / {rules,data,list,items} / {name: file.json} 三种索引结构。
  static List<dynamic> _extract(dynamic decoded) {
    if (decoded is List) return decoded;
    if (decoded is Map) {
      for (final k in ['rules', 'data', 'list', 'items']) {
        final v = decoded[k];
        if (v is List && v.isNotEmpty) return v;
      }
      final values = decoded.values.toList();
      if (values.isNotEmpty && values.every((e) => e is String)) {
        return values;
      }
    }
    return const <dynamic>[];
  }
}
