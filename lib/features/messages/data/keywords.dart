import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/grpc/im.dart';

typedef BlockedKeywords = ({
  Set<String> words,
  int maxLength,
  int? maxCount,
  String limitText,
});

abstract interface class KeywordSource {
  bool get current;
  Future<LoadingState<BlockedKeywords>> load();
  Future<LoadingState<String>> change(String word, {required bool block});
}

final class MessageKeywords implements KeywordSource {
  final _owner = activeAccounts.main;
  @override
  bool get current => identical(activeAccounts.main, _owner);

  @override
  Future<LoadingState<BlockedKeywords>> load() async {
    final result = await ImGrpc.keywordBlockingList();
    return result.mapSuccess(
      (value) => (
        words: Set<String>.unmodifiable(value.items.map((e) => e.keyword)),
        maxLength: value.charLimit > 0 ? value.charLimit : 20,
        maxCount: value.listLimit > 0 ? value.listLimit : null,
        limitText: value.listLimitText,
      ),
    );
  }

  @override
  Future<LoadingState<String>> change(
    String word, {
    required bool block,
  }) async {
    if (block) {
      final result = await ImGrpc.keywordBlockingAdd(word);
      return result.mapSuccess(
        (reply) => reply.item.keyword.isEmpty ? word : reply.item.keyword,
      );
    }
    final result = await ImGrpc.keywordBlockingDelete(word);
    return result.mapSuccess((_) => word);
  }
}
