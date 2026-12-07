/// 受限 JSONPath 子集（与 Kazumi 一致：必须以 `$` 开头，
/// 不支持递归 `..`、过滤表达式 `[?(...)]`、切片）。
abstract final class MiniJsonPath {
  static List<dynamic> eval(dynamic root, String path) {
    final s = path.trim();
    if (!s.startsWith(r'$')) return <dynamic>[root];
    var cur = <dynamic>[root];
    var i = 1;
    while (i < s.length && cur.isNotEmpty) {
      final c = s[i];
      if (c == '.') {
        var j = i + 1;
        while (j < s.length && _isKeyChar(s.codeUnitAt(j))) {
          j++;
        }
        if (j == i + 1) {
          i++;
          continue;
        }
        final key = s.substring(i + 1, j);
        final next = <dynamic>[];
        for (final v in cur) {
          if (v is Map && v.containsKey(key)) next.add(v[key]);
        }
        cur = next;
        i = j;
      } else if (c == '[') {
        final j = s.indexOf(']', i);
        if (j < 0) break;
        final inner = s.substring(i + 1, j).trim();
        final next = <dynamic>[];
        if (inner == '*') {
          for (final v in cur) {
            if (v is List) {
              next.addAll(v);
            } else if (v is Map) {
              next.addAll(v.values);
            }
          }
        } else {
          final idx = int.tryParse(
            inner.replaceAll("'", '').replaceAll('"', ''),
          );
          if (idx != null) {
            for (final v in cur) {
              if (v is List && idx >= 0 && idx < v.length) {
                next.add(v[idx]);
              } else if (v is Map && idx >= 0 && idx < v.length) {
                next.add(v.values.elementAt(idx));
              }
            }
          } else {
            // $.data['key'] 形式
            final key =
                inner.length >= 2 &&
                    (inner.startsWith("'") && inner.endsWith("'") ||
                        inner.startsWith('"') && inner.endsWith('"'))
                ? inner.substring(1, inner.length - 1)
                : inner;
            for (final v in cur) {
              if (v is Map && v.containsKey(key)) next.add(v[key]);
            }
          }
        }
        cur = next;
        i = j + 1;
      } else {
        i++;
      }
    }
    return cur;
  }

  static String first(dynamic root, String path) {
    final r = eval(root, path);
    if (r.isEmpty) return '';
    final v = r.first;
    if (v == null) return '';
    return v is String ? v : v.toString();
  }

  /// 把结果里嵌套的 List 摊平一层（API 规则常返回 `[[...],[...]]`）。
  static bool _isKeyChar(int c) =>
      (c >= 65 && c <= 90) ||
      (c >= 97 && c <= 122) ||
      (c >= 48 && c <= 57) ||
      c == 95 ||
      c == 45;

  static List<dynamic> flatten(List<dynamic> input) {
    final out = <dynamic>[];
    for (final e in input) {
      if (e is List) {
        out.addAll(e);
      } else {
        out.add(e);
      }
    }
    return out;
  }
}
