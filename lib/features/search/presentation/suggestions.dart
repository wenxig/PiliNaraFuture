import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/sliver.dart';
import 'package:pilinarafuture/models/search/suggest.dart';
import 'package:pilinarafuture/utils/em.dart';

/// Only the last result stays visible while closing. It has no input,
/// keyboard focus or semantics once the query changes.
class SearchSuggestions extends StatefulWidget {
  const SearchSuggestions({
    super.key,
    required this.items,
    required this.onChoose,
  });

  final List<SearchSuggestion> items;
  final ValueChanged<String> onChoose;

  @override
  State<SearchSuggestions> createState() => _SearchSuggestionsState();
}

class _SearchSuggestionsState extends State<SearchSuggestions> {
  late List<SearchSuggestion> _rows = widget.items;
  @override
  void didUpdateWidget(SearchSuggestions oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.items.isNotEmpty) _rows = widget.items;
  }

  @override
  Widget build(BuildContext context) {
    final open = widget.items.isNotEmpty;
    final rows = _rows;
    return SliverMorph(
      open: open,
      sliver: SliverList.builder(
        itemCount: rows.length,
        itemBuilder: (context, index) {
          final row = rows[index];
          return ExcludeSemantics(
            excluding: !open,
            child: InkWell(
              canRequestFocus: open,
              borderRadius: const BorderRadius.all(Radius.circular(4)),
              onTap: !open
                  ? null
                  : () {
                      if (mounted && identical(rows, widget.items)) {
                        widget.onChoose(row.term);
                      }
                    },
              child: Padding(
                padding: const EdgeInsets.only(left: 20, top: 9, bottom: 9),
                child: Text.rich(
                  TextSpan(
                    children: [
                      for (final part in Em.regTitle(row.text))
                        TextSpan(
                          text: part.text,
                          style: part.isEm
                              ? TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Theme.of(context).colorScheme.primary,
                                )
                              : null,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
