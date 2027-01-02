import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/messages/data/keywords.dart';
import 'package:pilinarafuture/presentation/page_model.dart';
import 'package:pilinarafuture/state/signals.dart';

class WhisperBlockController
    extends DetailPageModel<BlockedKeywords, BlockedKeywords> {
  WhisperBlockController(this.source);
  final KeywordSource source;
  final _pending = <String>{};
  final adding = signal(false);
  bool get current => !disposed && source.current;

  @override
  void initialize() {
    super.initialize();
    queryData();
  }

  @override
  Future<LoadingState<BlockedKeywords>> customGetData() async {
    if (!current) return const Failure(null, kind: FailureKind.cancelled);
    final data = await source.load();
    return current ? data : const Failure(null, kind: FailureKind.cancelled);
  }

  Future<LoadingState<String>?> change(
    String word, {
    required bool block,
  }) async {
    final state = loadingState.peek().dataOrNull;
    if (!current ||
        state == null ||
        word.isEmpty ||
        state.words.contains(word) == block ||
        (block && adding.peek()) ||
        !_pending.add(word)) {
      return null;
    }
    if (block) adding.value = true;
    try {
      final result = await source.change(word, block: block);
      if (!current) return null;
      final latest = loadingState.peek().dataOrNull;
      if (result case Success(:final response) when latest != null) {
        final words = Set.of(latest.words);
        if (block) {
          words.add(response);
        } else {
          words.remove(word);
        }
        loadingState.value = Success((
          words: Set<String>.unmodifiable(words),
          maxLength: latest.maxLength,
          maxCount: latest.maxCount,
          limitText: latest.limitText,
        ));
      }
      return result;
    } finally {
      _pending.remove(word);
      if (block && !disposed) adding.value = false;
    }
  }
}
