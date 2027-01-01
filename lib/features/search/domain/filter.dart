import 'package:pilinarafuture/domain/keyword_patterns.dart';

/// One immutable predicate per edit. Titles are regexes. Tags after a leading
/// "#" are literal substrings. A missing source is not an empty source:
/// e.g. courses do not participate in tag matching, untagged videos do.
final class SearchFilter {
  SearchFilter(Iterable<String> include, Iterable<String> exclude)
    : _include = _Terms(include),
      _exclude = _Terms(exclude);

  final _Terms _include;
  final _Terms _exclude;

  bool get empty => _include.empty && _exclude.empty;

  bool accepts(String? title, Iterable<String>? tags) {
    if (title != null && _exclude.title.hasMatch(title)) return false;
    final byTitle = title != null && _include.title.isNotEmpty;
    final byTag = tags != null && _include.tags.isNotEmpty;
    var accepted =
        (!byTitle && !byTag) || (byTitle && _include.title.hasMatch(title));
    if (tags != null && (!accepted && byTag || _exclude.tags.isNotEmpty)) {
      for (final tag in tags) {
        final folded = tag.toLowerCase();
        if (_exclude.contains(folded)) return false;
        if (!accepted && _include.contains(folded)) {
          if (_exclude.tags.isEmpty) return true;
          accepted = true;
        }
      }
    }
    return accepted;
  }

  List<T> filter<T>(
    List<T> source,
    String? Function(T) title, {
    Iterable<String>? Function(T)? getTags,
  }) {
    if (empty) return source;
    final readTags = _include.tags.isNotEmpty || _exclude.tags.isNotEmpty
        ? getTags
        : null;
    return [
      for (final item in source)
        if (accepts(title(item), readTags?.call(item))) item,
    ];
  }
}

final class _Terms {
  factory _Terms(Iterable<String> entries) {
    final patterns = <String>[];
    final tags = <String>{};
    for (final word in entries) {
      if (word.startsWith('#')) {
        final tag = word.substring(1).trim().toLowerCase();
        if (tag.isNotEmpty) tags.add(tag);
      } else {
        patterns.add(word);
      }
    }
    // Validate separately so an invalid imported rule cannot hide its peers.
    // Group-free alternatives share a scan. Keep captures independent to
    // preserve backreference numbers and allow repeated named groups.
    final valid = KeywordPatterns.compileEntries(patterns);
    final title =
        valid.length > 1 && valid.every((rule) => !rule.pattern.contains('('))
        ? [
            RegExp(
              valid.map((rule) => rule.pattern).join('|'),
              caseSensitive: false,
            ),
          ]
        : valid;
    return _Terms._(title, tags.toList(growable: false));
  }

  const _Terms._(this.title, this.tags);
  final List<RegExp> title;
  final List<String> tags;
  bool get empty => title.isEmpty && tags.isEmpty;

  bool contains(String tag) {
    for (final term in tags) {
      if (tag.contains(term)) return true;
    }
    return false;
  }
}
