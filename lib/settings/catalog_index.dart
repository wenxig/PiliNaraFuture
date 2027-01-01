import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/shorts_background_mode.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/settings/settings.dart';

bool visibleSetting(Node node) => !node.mobileOnly || PlatformUtils.isMobile;

Node? findSettingNode(String id, [List<Node> roots = categories]) {
  final stack = roots.toList();
  while (stack.isNotEmpty) {
    final node = stack.removeLast();
    if (!visibleSetting(node)) continue;
    if (node.id == id) return node;
    stack.addAll(node.children);
  }
  return null;
}

Iterable<(Node, String)> catalogEntries([List<Node> roots = categories]) sync* {
  final stack = [for (final n in roots.reversed) (n, '')];
  while (stack.isNotEmpty) {
    final (n, path) = stack.removeLast();
    if (!visibleSetting(n)) continue;
    if (n.children.isEmpty) {
      yield (n, path);
    } else {
      final next = [if (path.isNotEmpty) path, tr(n.title)].join(' › ');
      for (final child in n.children.reversed) {
        stack.add((child, next));
      }
    }
  }
}

typedef SettingRoute = (Node, String);

extension SettingLabels on SettingRoute {
  String get title => tr($1.title);
  String get hints => [
    $2,
    if ($1.description case final desc?) tr(desc),
    if ($1.field is BackgroundKey)
      ...ShortsBackgroundMode.values.map((e) => e.label),
  ].join(' ');
}

/// The same query works in a single group and across legacy editors. Index
/// translated labels once. Re-read only live summaries such as a changed path.
final class SettingsIndex<T> {
  static final _spaces = RegExp(r'\s+');
  final _entries = <({T item, String label, String? Function()? extra})>[];
  void add(T item, String title, String? hint, {String? Function()? extra}) {
    final label = hint == null ? title : '$title $hint';
    _entries.add((item: item, label: label.toLowerCase(), extra: extra));
  }

  List<T> matching(String query) {
    final input = query.trim().toLowerCase();
    if (input.isEmpty) return [for (final entry in _entries) entry.item];
    final words = input.split(_spaces);
    final items = <T>[];
    for (final entry in _entries) {
      if (words.every(entry.label.contains)) {
        items.add(entry.item);
      } else if (entry.extra?.call()?.toLowerCase() case final text?) {
        if (words.every(
          (word) => entry.label.contains(word) || text.contains(word),
        )) {
          items.add(entry.item);
        }
      }
    }
    return items;
  }
}
