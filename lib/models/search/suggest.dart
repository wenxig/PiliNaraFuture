/// A malformed tag cannot hide valid suggestions in the same response.
/// The committed term stays separate from the highlighted display string.
final class SearchSuggestModel {
  SearchSuggestModel.fromJson(Map<String, dynamic> json)
    : items = List.unmodifiable(_decode(json['tag']));

  final List<SearchSuggestion> items;
  static Iterable<SearchSuggestion> _decode(Object? tags) sync* {
    if (tags is! List) return;
    for (final tag in tags) {
      if (tag case {'term': final String term} when term.trim().isNotEmpty) {
        final name = tag['name'];
        yield (
          term: term,
          text: name is String && name.isNotEmpty ? name : term,
        );
      }
    }
  }
}

typedef SearchSuggestion = ({String term, String text});
