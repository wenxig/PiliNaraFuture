import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/messages/application/sharing.dart';
import 'package:pilinarafuture/features/people/domain/contact.dart';
import 'package:pilinarafuture/models/dynamics/up_item.dart';

final class _Source implements ShareSource {
  @override
  bool current = true;
  final calls = <String>[];
  late FutureOr<bool> Function(int) onCard = (_) => true;
  late FutureOr<bool> Function(int) onNote = (_) => true;
  @override
  Future<bool> card(int mid) async {
    calls.add('card $mid');
    return onCard(mid);
  }

  @override
  Future<bool> note(int mid, String text) async {
    calls.add('text $mid $text');
    return onNote(mid);
  }

  @override
  Future<List<Contact>> recent() async => [first, second, first];
}

const first = Contact(mid: 1, name: '1', avatar: '');
const second = Contact(mid: 2, name: '2', avatar: '');

void main() {
  test('followers and following use the same immutable contact snapshot', () {
    final user = UpItem(mid: 42);
    final empty = Contact.fromProfile(user);
    expect((empty.mid, empty.name, empty.avatar), (42, 'UID 42', ''));
    user
      ..uname = 'Author'
      ..face = 'cover';
    final selected = Contact.fromProfile(user);
    user.uname = 'Changed';
    expect((selected.name, selected.avatar), ('Author', 'cover'));
  });
  test(
    'video shares reject missing values and restore numeric legacy identifiers',
    () {
      expect(sharedVideo(), isNull);
      expect(sharedVideo(aid: 'bad', bvid: ''), isNull);
      expect(sharedVideo(aid: 0), isNull);
      expect(sharedVideo(aid: -13), isNull);
      final target = sharedVideo(aid: '170001')!;
      expect(target.aid, 170001);
      expect(target.bvid, 'BV17x411w7KC');
      expect(sharedVideo(aid: 170001), target);
      expect(sharedVideo(bvid: target.bvid), target);
      expect(sharedVideo(bvid: 'invalid'), isNull);
      expect(sharedVideo(bvid: 'invalid', aid: '170001'), target);
      expect(sharedVideo(bvid: target.bvid, aid: 41), target);
    },
  );
  late _Source source;
  late ShareDraft draft;
  setUp(() async {
    source = _Source();
    draft = ShareDraft(source);
    await draft.load();
  });

  test('recent contacts are unique, a repeated selection moves to front without duplication', () async {
    expect(draft.contacts, [first, second]);
    expect(await draft.send(''), ShareResult.empty);
    draft
      ..choose(second)
      ..choose(second);
    expect(draft.contacts, [second, first]);
    expect(draft.selected(2), isTrue);
    draft.toggle(2);
    expect(draft.selected(2), isFalse);
    expect(source.calls, isEmpty);
  });
  test(
    'double submit and roster changes cannot affect an active batch',
    () async {
      final done = Completer<bool>();
      source.onCard = (_) => done.future;
      draft.choose(second);
      final sending = draft.send('');
      draft
        ..choose(first)
        ..toggle(2);
      expect(await draft.send('late'), ShareResult.busy);
      expect(draft.selected(1), isFalse);
      expect(draft.selected(2), isTrue);
      done.complete(true);
      expect(await sending, ShareResult.sent);
      expect(source.calls, ['card 2']);
      expect(draft.selected(2), isFalse);
      expect(draft.sending, isFalse);
    },
  );
  test(
    'mixed failures retry only missing recipients and missing text',
    () async {
      draft
        ..choose(first)
        ..choose(second);
      source.onNote = (id) => id != 1;
      expect(await draft.send('message'), ShareResult.partial);
      expect(draft.selected(1), isTrue);
      expect(draft.selected(2), isFalse);
      source.calls.clear();
      source.onNote = (_) => true;
      expect(await draft.send('updated'), ShareResult.sent);
      expect(source.calls, ['text 1 updated']);
    },
  );
  test('a broken recipient cannot strand the rest of the batch', () async {
    draft
      ..choose(first)
      ..choose(second);
    source.onCard = (id) => id == 2 ? throw StateError('failed') : true;
    expect(await draft.send(''), ShareResult.partial);
    expect(draft.selected(1), isFalse);
    expect(draft.selected(2), isTrue);
    expect(await draft.send(''), ShareResult.failed);
    expect(draft.sending, isFalse);
    source.onCard = (_) => true;
    expect(await draft.send(''), ShareResult.sent);
    expect(source.calls, ['card 1', 'card 2', 'card 2', 'card 2']);
  });
  test(
    'changing the sender prevents sending the follow-up from the wrong account',
    () async {
      source.onCard = (id) {
        source.current = false;
        return true;
      };
      draft.choose(first);
      expect(await draft.send('message'), ShareResult.partial);
      expect(await draft.send('message'), ShareResult.failed);
      expect(source.calls, ['card 1']);
    },
  );
}
