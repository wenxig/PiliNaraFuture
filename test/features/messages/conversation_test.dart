import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/messages/application/conversation.dart';
import 'package:pilinarafuture/models_new/msg/im_user_infos/datum.dart';

class _Source implements ConversationSource {
  @override
  bool current = true;
  final commands = <(ConversationOption, bool)>[];
  final reply = Completer<LoadingState<void>>();
  final pins = Completer<LoadingState<bool?>>();
  int accessReads = 0;

  @override
  Future<LoadingState<ConversationAccess>> access() async {
    accessReads++;
    return const Success((push: true, blocked: false));
  }

  @override
  Future<LoadingState<List<ImUserInfosData>?>> user() async =>
      const Success(null);

  @override
  Future<LoadingState<bool?>> pin() => pins.future;
  @override
  Future<LoadingState<bool?>> mute() async => const Success(null);

  @override
  Future<LoadingState<void>> update(ConversationOption option, bool enabled) {
    commands.add((option, enabled));
    return reply.future;
  }
}

void main() {
  late _Source source;
  late ConversationSettings settings;
  setUp(() async {
    source = _Source();
    settings = ConversationSettings(source)..start();
    await settings.load(.block);
  });
  tearDown(() => settings.dispose());

  test(
    'shared access reads and independent commits to explicit target values',
    () async {
      expect(source.accessReads, 1);
      expect(settings[.push].value.data, true);
      final first = settings.change(.push, false);
      final second = settings.change(.block, true);
      await settings.change(.block, true);
      expect(source.commands, [
        (ConversationOption.push, false),
        (ConversationOption.block, true),
      ]);
      expect(settings.saving(.block), isTrue);
      source.reply.complete(const Success(null));
      await (first, second).wait;
      expect(settings.saving(.block), isFalse);
      expect(settings[.push].value.data, false);
      expect(settings[.block].value.data, true);
    },
  );

  test(
    'unsupported, pending, denied and stale changes never reach the server',
    () async {
      await settings.change(.mute, true);
      await settings.change(.pin, true);
      await settings.change(.block, true, confirm: () async => false);
      await settings.change(
        .block,
        true,
        confirm: () async {
          source.current = false;
          return true;
        },
      );
      expect(source.commands, isEmpty);
      expect(settings[.block].value.data, false);
    },
  );

  test('a rejected write retains the old choice and frees its lock', () async {
    source.pins.complete(const Success(true));
    await settings.load(.pin);
    source.reply.complete(const Failure('blocked'));
    final error = await settings.change(.pin, false);
    expect(error?.errMsg, 'blocked');
    expect(settings[.pin].value.data, true);
    expect(settings.saving(.pin), isFalse);
  });

  test(
    'closing a page during load and write does not update its state',
    () async {
      final write = settings.change(.push, false);
      final read = settings.load(.pin);
      settings.dispose();
      source.pins.complete(const Success(true));
      source.reply.complete(const Success(null));
      await (read, write).wait;
      expect(settings[.push].value.data, true);
      expect(settings[.pin].value, isA<Loading>());
    },
  );

  test('success projection preserves nullable data and typed failures', () {
    const error = Failure('unavailable', kind: FailureKind.network);
    const LoadingState<int?> failed = error;
    expect(failed.mapSuccess((value) => value?.toString()), same(error));
    expect(const Success<int?>(null).mapSuccess((value) => value ?? 5).data, 5);
    expect(
      LoadingState<int>.loading().mapSuccess((value) => value.toString()),
      isA<Loading>(),
    );
  });
}
