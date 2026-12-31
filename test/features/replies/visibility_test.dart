import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/replies/application/visibility.dart';

void main() {
  const target = 4294967297;
  const root = 32;
  late bool active;
  late LoadingState<bool> latest;
  late List<(int, int, bool)> calls;
  late LoadingState<ThreadSample> Function(int root, int page, bool user) load;
  late ReplyVisibility probe;
  LoadingState<ThreadSample> page(
    List<int> ids, {
    int? parent = root,
    bool end = true,
  }) => Success((ids: ids, root: parent, last: end));

  setUp(() {
    active = true;
    latest = const Success(false);
    calls = [];
    load = (_, _, _) => throw StateError('unexpected fetch');
    probe = ReplyVisibility(
      current: () => active,
      listed: () async => latest,
      thread: (parent, index, signed) async {
        calls.add((parent, index, signed));
        return load(parent, index, signed);
      },
    );
  });

  test('an anonymous match needs no additional requests', () async {
    latest = const Success(true);
    expect(await probe.check(root: 0, id: target), VisibilityEvidence.listed);
    expect(calls, isEmpty);
  });
  test(
    'a direct match needs the requested root even for successful responses',
    () async {
      load = (parent, _, _) => page([], parent: parent);
      expect(await probe.check(root: 0, id: target), VisibilityEvidence.direct);
      expect(calls, [(target, 1, true), (target, 1, false)]);
      load = (parent, _, signed) => page([], parent: signed ? parent : root);
      expect(
        await probe.check(root: 0, id: target),
        VisibilityEvidence.inconclusive,
      );
    },
  );
  test('only a matching signed response paired with missing public evidence qualifies', () async {
    load = (parent, _, signed) => signed
        ? page([], parent: parent)
        : const Failure('restricted', code: 12022);
    expect(
      await probe.check(root: 0, id: target),
      VisibilityEvidence.signedOnly,
    );
    load = (parent, _, signed) => signed
        ? page([], parent: null)
        : const Failure('restricted', code: 12022);
    expect(
      await probe.check(root: 0, id: target),
      VisibilityEvidence.inconclusive,
    );
    load = (parent, _, signed) => signed
        ? page([], parent: parent)
        : const Failure('limited', code: -412);
    expect(
      await probe.check(root: 0, id: target),
      VisibilityEvidence.inconclusive,
    );
  });
  test(
    'a transport failure cannot be confused with a missing comment',
    () async {
      for (final kind in [
        FailureKind.timeout,
        FailureKind.network,
        FailureKind.malformed,
      ]) {
        load = (parent, _, signed) =>
            signed ? page([], parent: parent) : Failure('12022', kind: kind);
        expect(
          await probe.check(root: 0, id: target),
          VisibilityEvidence.inconclusive,
        );
        expect(
          await probe.check(root: root, id: target),
          VisibilityEvidence.inconclusive,
        );
      }
      latest = const Failure('bad response', kind: FailureKind.malformed);
      expect(
        await probe.check(root: 0, id: target),
        VisibilityEvidence.inconclusive,
      );
    },
  );
  test('scan overlapping pages, stop at the anonymous match and avoid a private read', () async {
    load = (_, index, _) =>
        index == 1 ? page([1, 2], end: false) : page([2, target]);
    expect(
      await probe.check(root: root, id: target),
      VisibilityEvidence.listed,
    );
    expect(calls, [(root, 1, false), (root, 2, false)]);
  });
  test(
    'repeated pages and mismatched threads terminate as inconclusive',
    () async {
      load = (_, index, _) {
        if (index > 2) throw StateError('runaway');
        return page(index == 1 ? [2, 3] : [3, 2], end: false);
      };
      expect(
        await probe.check(root: root, id: target),
        VisibilityEvidence.inconclusive,
      );
      expect(calls.length, 2);
      load = (_, _, _) => page([target], parent: 41);
      expect(
        await probe.check(root: root, id: target),
        VisibilityEvidence.inconclusive,
      );
    },
  );
  test('a private match is separate from absence in both views', () async {
    load = (_, _, user) => page(user ? [target] : [3]);
    expect(
      await probe.check(root: root, id: target),
      VisibilityEvidence.signedOnly,
    );
    expect(calls, [(root, 1, false), (root, 1, true)]);
    load = (_, _, _) => page([]);
    expect(
      await probe.check(root: root, id: target),
      VisibilityEvidence.missing,
    );
  });
  test('stop immediately after the acting account changes', () async {
    load = (_, _, _) {
      active = false;
      return page([target]);
    };
    expect(
      await probe.check(root: root, id: target),
      VisibilityEvidence.cancelled,
    );
    expect(
      await probe.check(root: 0, id: target),
      VisibilityEvidence.cancelled,
    );
    expect(calls.length, 1);
  });
}
