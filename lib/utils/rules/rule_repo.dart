import 'dart:convert';

import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/utils/rules/rule_model.dart';

/// 规则仓库：Hive setting box 里的 `customRules`（与上一版管理页共用）。
/// 读出来立刻是 AnimeRule，改完保存即时生效，不需要重启。
abstract final class RuleRepo {
  static const String key = 'customRules';

  static List<AnimeRule> all() {
    final raw = prefs.stored(K.customRules);
    if (raw is! String || raw.isEmpty) return <AnimeRule>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <AnimeRule>[];
      return decoded
          .whereType<Map<Object?, Object?>>()
          .map((e) => AnimeRule.fromMap(Map<String, dynamic>.from(e)))
          .where((r) => r.name.trim().isNotEmpty)
          .toList();
    } catch (_) {
      return <AnimeRule>[];
    }
  }

  static Future<void> save(List<dynamic> raw) =>
      prefs.write(K.customRules.to(jsonEncode(raw)));
}
