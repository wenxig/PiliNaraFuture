import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/people/application/relationships.dart';
import 'package:pilinarafuture/features/people/presentation/groups.dart';
import 'package:pilinarafuture/models/member/tags.dart';
import 'package:pilinarafuture/models_new/relation/data.dart';

final class _Source implements RelationshipSource {
  @override
  bool current = true;
  final reads = <Completer<LoadingState<RelationData>>>[];
  final commands = <(int, RelationChange, Completer<LoadingState<void>>)>[];
  List<int>? saved;
  @override
  Future<LoadingState<RelationData>> fetch(int mid) {
    final result = Completer<LoadingState<RelationData>>();
    reads.add(result);
    return result.future;
  }

  @override
  Future<LoadingState<void>> change(int mid, RelationChange change) {
    final result = Completer<LoadingState<void>>();
    commands.add((mid, change, result));
    return result.future;
  }

  @override
  Future<LoadingState<void>> setGroups(int mid, List<int> groups) async {
    saved = groups;
    return const Success(null);
  }
}

void main() {
  late _Source source;
  late Relationships session;
  setUp(() {
    source = _Source();
    session = Relationships(source);
  });
  final cancelled = isA<Failure>().having(
    (e) => e.kind,
    'kind',
    FailureKind.cancelled,
  );
  test('a late read cannot overwrite an accepted follow or invalidate its replacement', () async {
    final old = session.read(12);
    expect(session.read(12), same(old));
    final write = session.change(12, .follow);
    source.commands.single.$3.complete(const Success(null));
    expect((await write).isSuccess, isTrue);
    final fresh = session.read(12);
    source.reads.first.complete(const Success(RelationData(attribute: 0)));
    expect(await old, cancelled);
    expect(session.read(12), same(fresh));
    source.reads.last.complete(const Success(RelationData(attribute: 2)));
    expect((await fresh).data.attribute, 2);
    expect(source.reads, hasLength(2));
  });

  test(
    'conflicts are ignored only for the same creator and release on failure',
    () async {
      final first = session.change(12, .block);
      expect(await session.change(12, .unblock), cancelled);
      expect(await session.setGroups(12, [3]), cancelled);
      expect(source.saved, isNull);
      final second = session.change(45, .follow);
      expect(source.commands, hasLength(2));
      source.commands.last.$3.complete(const Success(null));
      expect((await second).isSuccess, isTrue);
      source.commands.first.$3.complete(const Failure('offline'));
      expect(await first, isA<Failure>());
      expect(session.canChange(12), isTrue);
    },
  );

  test(
    'a login change drops both acknowledgements and subsequent commands',
    () async {
      final write = session.change(12, .removeFan);
      final read = session.read(13);
      source.current = false;
      source.commands.single.$3.complete(const Success(null));
      source.reads.single.complete(const Success(RelationData()));
      expect(await write, cancelled);
      expect(await read, cancelled);
      expect(await session.change(12, .block), cancelled);
      expect(source.commands, hasLength(1));
    },
  );

  test(
    'group changes retain mutual status and leave the old response intact',
    () {
      final raw = [4, -10];
      final before = RelationData.fromJson({
        'attribute': 4,
        'special': 1,
        'mtime': 132,
        'tag': raw,
      });
      final updated = before.withGroups([0, 5, 5]);
      expect(before.displayAttribute, -10);
      expect(before.tag, [4, -10]);
      expect(updated.tag, [5]);
      expect(updated.displayAttribute, 4);
      expect(updated.mtime, 132);
      expect(updated.followed, isTrue);
      expect(() => before.tag!.clear(), throwsUnsupportedError);
      expect(() => updated.tag!.clear(), throwsUnsupportedError);
    },
  );

  testWidgets(
    'group draft updates counts locally and cancelling keeps originals',
    (tester) async {
      final groups = [
        MemberTagItemModel(tagid: 0, name: 'default', count: 1),
        MemberTagItemModel(tagid: 3, name: 'travel', count: 5),
        MemberTagItemModel(tagid: 7, name: 'music', count: 1),
      ];
      final tags = [3];
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => showModalBottomSheet<Set<int>>(
                context: context,
                isScrollControlled: true,
                builder: (_) => FollowGroupsPanel(
                  mid: 12,
                  tags: tags,
                  session: session,
                  load: () async => Success(groups),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      Future<void> tap(String label) async {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }

      await tap('open');
      expect(find.text('default (1)'), findsNothing);
      await tap('travel (5)');
      expect(find.text('travel (4)'), findsOneWidget);
      await tap('music (1)');
      expect(find.text('music (2)'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(groups.map((g) => g.count), [1, 5, 1]);
      expect(tags, [3]);
      expect(source.saved, isNull);
      await tap('open');
      expect(find.text('travel (5)'), findsOneWidget);
      expect(find.text('music (1)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'the default group is exclusive and duplicate IDs are not sent',
    () async {
      final groups = [0, 3, 5, 3, -10];
      final result = session.setGroups(12, groups);
      groups.clear();
      expect((await result).isSuccess, isTrue);
      expect(source.saved, [3, 5, -10]);
      expect(() => source.saved!.clear(), throwsUnsupportedError);
      await session.setGroups(12, [0]);
      expect(source.saved, isEmpty);
    },
  );
}
