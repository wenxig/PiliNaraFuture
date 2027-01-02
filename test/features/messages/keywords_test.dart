import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/messages/data/keywords.dart';
import 'package:pilinarafuture/pages/whisper_block/controller.dart';

final class _Source implements KeywordSource {
  @override
  bool current = true;
  final writes = <(String, bool)>[];
  final outcomes = <Completer<LoadingState<String>>>[];
  @override
  Future<LoadingState<BlockedKeywords>> load() async => const Success((
    words: {'a', 'b'},
    maxLength: 14,
    maxCount: 5,
    limitText: '',
  ));
  @override
  Future<LoadingState<String>> change(String word, {required bool block}) {
    writes.add((word, block));
    final result = Completer<LoadingState<String>>();
    outcomes.add(result);
    return result.future;
  }
}

void main() {
  late _Source source;
  late WhisperBlockController model;
  setUp(() async {
    source = _Source();
    model = WhisperBlockController(source)..start();
    await model.queryData();
  });
  tearDown(() => model.dispose());
  test(
    'duplicate taps do not double count, distinct acknowledgements commute',
    () async {
      final add = model.change('c', block: true);
      expect(model.adding.value, isTrue);
      expect(await model.change('c', block: true), isNull);
      expect(await model.change('a', block: true), isNull);
      final remove = model.change('a', block: false);
      expect(await model.change('a', block: false), isNull);
      expect(source.writes, [('c', true), ('a', false)]);
      source.outcomes.last.complete(const Success('a'));
      await remove;
      source.outcomes.first.complete(const Success('C'));
      await add;
      final rules = model.loadingState.value.data;
      expect(rules.words, {'b', 'C'});
      expect(rules.maxLength, 14);
      expect(rules.maxCount, 5);
      expect(model.adding.value, isFalse);
    },
  );
  test('retry is available after failure; a result is revoked when switching accounts', () async {
    final pending = model.change('d', block: true);
    source.outcomes.first.complete(const Failure('offline'));
    expect(await pending, isA<Failure>());
    final retry = model.change('d', block: true);
    source.current = false;
    source.outcomes.last.complete(const Success('d'));
    expect(await retry, isNull);
    expect(model.loadingState.value.data.words, {'a', 'b'});
    expect(model.adding.value, isFalse);
  });
}
