abstract final class KeywordPatterns {
  /// 解析关键词存储串，返回可追加的独立列表。
  /// 支持旧格式（`|` 分隔）与新格式（`\n` 分隔）。
  static List<String> parse(String stored) {
    if (stored.isEmpty) return [];
    // 不含换行但含 `|`：可能是旧格式的多关键词，也可能是用户手写的一条正则
    if (!stored.contains('\n') && stored.contains('|')) {
      final parts = stored
          .split('|')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
      if (parts.length > 1) {
        final hasComplexRegex = parts.any(
          (p) =>
              p.contains('(') ||
              p.contains('[') ||
              p.contains('{') ||
              p.contains('\\') ||
              p.contains('^') ||
              p.contains('\$'),
        );
        // 含正则语法时整串视作一条正则，不拆
        if (hasComplexRegex) return [stored];
      } else {
        return [stored];
      }
      return parts;
    }
    return stored
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  /// 逐项编译关键词为独立正则，命中任一即过滤。
  /// 单项非法时只跳过该项，不影响同列表其他项。
  static List<RegExp> compile(String stored) => compileEntries(parse(stored));

  static List<RegExp> compileEntries(Iterable<String> patterns) =>
      List.unmodifiable(patterns.map(_tryCompile).whereType<RegExp>());

  static bool isValid(String pattern) => _tryCompile(pattern) != null;

  static RegExp? _tryCompile(String pattern) {
    try {
      return RegExp(pattern, caseSensitive: false);
    } on FormatException {
      // Do not write user-defined expressions to application logs.
      return null;
    }
  }
}

/// 关键词过滤规则列表的匹配入口，语义等价于逐项独立匹配、命中任一。
extension RegExpListMatch on List<RegExp> {
  bool hasMatch(String input) {
    if (length == 1) return first.hasMatch(input);
    for (final rule in this) {
      if (rule.hasMatch(input)) return true;
    }
    return false;
  }
}
