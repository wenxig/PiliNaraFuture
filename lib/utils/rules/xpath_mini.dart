import 'package:html/dom.dart' as dom;

/// 受限 XPath 子集求值器（纯 Dart，不新增依赖）。
///
/// 支持 Kazumi 规则实际用到的语法：
///   · `//tag`          后代匹配
///   · `/tag`           直接子元素
///   · `tag[n]`         1-based 下标
///   · `tag[@attr]`     属性存在
///   · `*`
///   · `text()`         取文本
///   · `@href`          取属性
/// 不支持 `..`、函数、谓词表达式（Kazumi 也只承诺 XPath 子集）。
///
/// 规则里的 searchName / searchResult / chapterResult 是相对
/// searchList / chapterRoads 节点的路径，所以 [values] 的 root 直接传
/// 那个 Element；`//` 开头表示在该子树内做后代查找。
abstract final class MiniXPath {
  static List<dom.Element> elements(dom.Node root, String xpath) =>
      _evaluate(root, xpath).elements;

  static List<String> values(dom.Node root, String xpath, {bool link = true}) {
    final r = _evaluate(root, xpath);
    final ext = r.extractor;
    final out = <String>[];
    for (final el in r.elements) {
      String v;
      if (ext == null) {
        // 规则只写到 `//a` 时，优先取 href，否则取文本
        final href = link ? el.attributes['href'] : null;
        v = (href != null && href.isNotEmpty) ? href : el.text;
      } else if (ext == 'text()') {
        v = el.text;
      } else if (ext.startsWith('@')) {
        v = el.attributes[ext.substring(1)] ?? '';
      } else {
        v = el.text;
      }
      final s = v.trim();
      if (s.isNotEmpty) out.add(s);
    }
    return out;
  }

  static _XResult _evaluate(dom.Node root, String xpath) {
    final path = xpath.trim().replaceFirst(RegExp(r'^\.(?=/)'), '');
    if (path.isEmpty || path == '.') {
      return _XResult(
        root is dom.Element ? <dom.Element>[root] : _children(root),
        null,
      );
    }

    final tokens = _tokenize(path);
    final steps = <_Step>[];
    String? extractor;
    for (final tk in tokens) {
      final seg = tk.$1;
      if (seg == 'text()' || seg.startsWith('@')) {
        extractor = seg;
        continue;
      }
      steps.add(_Step.parse(seg, tk.$2));
    }

    List<dom.Node> nodes = <dom.Node>[root];
    for (final st in steps) {
      final matched = <dom.Element>[];
      for (final n in nodes) {
        final pool = st.descendant ? _descendants(n) : _children(n);
        for (final el in pool) {
          if (st.matches(el)) matched.add(el);
        }
      }
      if (st.index != null) {
        final i = st.index! - 1;
        nodes = (i >= 0 && i < matched.length)
            ? <dom.Node>[matched[i]]
            : <dom.Node>[];
      } else {
        nodes = matched;
      }
      if (nodes.isEmpty) break;
    }
    return _XResult(nodes.whereType<dom.Element>().toList(), extractor);
  }

  /// 把 `/`、`//` 与路径段拆成 (段, 是否后代) 列表。
  static List<(String, bool)> _tokenize(String path) {
    final out = <(String, bool)>[];
    var i = 0;
    var descendant = false;
    while (i < path.length) {
      if (i + 1 < path.length && path[i] == '/' && path[i + 1] == '/') {
        descendant = true;
        i += 2;
        continue;
      }
      if (path[i] == '/') {
        i += 1;
        continue;
      }
      final j = path.indexOf('/', i);
      final end = j == -1 ? path.length : j;
      final seg = path.substring(i, end).trim();
      if (seg.isNotEmpty) out.add((seg, descendant));
      descendant = false;
      i = end;
    }
    return out;
  }

  static List<dom.Element> _children(dom.Node n) =>
      n.nodes.whereType<dom.Element>().toList();

  static List<dom.Element> _descendants(dom.Node n) {
    final out = <dom.Element>[];
    void walk(dom.Node node) {
      for (final child in node.nodes) {
        if (child is dom.Element) {
          out.add(child);
          walk(child);
        }
      }
    }

    walk(n);
    return out;
  }
}

class _XResult {
  const _XResult(this.elements, this.extractor);
  final List<dom.Element> elements;
  final String? extractor;
}

class _Step {
  const _Step(this.tag, this.index, this.requireAttr, this.descendant);

  final String tag;
  final int? index;
  final String? requireAttr;
  final bool descendant;

  static final RegExp _re = RegExp(
    r'^([A-Za-z0-9_*.\-]+)(?:\[(\d+)\])?(?:\[@([A-Za-z0-9_\-:.]+)(?:=[^\]]*)?\])?$',
  );

  static _Step parse(String seg, bool descendant) {
    final m = _re.firstMatch(seg);
    if (m == null) {
      return _Step(seg, null, null, descendant);
    }
    return _Step(
      m.group(1) ?? '*',
      m.group(2) == null ? null : int.tryParse(m.group(2)!),
      m.group(3),
      descendant,
    );
  }

  bool matches(dom.Element el) {
    final t = tag;
    if (t != '*' &&
        t.isNotEmpty &&
        (el.localName ?? '').toLowerCase() != t.toLowerCase()) {
      return false;
    }
    if (requireAttr != null && el.attributes[requireAttr] == null) {
      return false;
    }
    return true;
  }
}
