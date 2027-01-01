import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/utils/cdn_node_store.dart';

void main() {
  test(
    'refresh wins a late load, shares work, and only publishes durable entries',
    () async {
      final initial = Completer<CdnNodes>();
      final saved = Completer<void>();
      var requests = 0;
      var writes = 0;
      const updated = {
        'new': ['a.bilivideo.com'],
        'duplicate': ['a.bilivideo.com'],
      };
      final store = CdnDirectory(
        load: () => initial.future,
        fetch: () async {
          requests++;
          return updated;
        },
        persist: (_) async {
          writes++;
          await saved.future;
        },
      );
      final cold = store.read();
      final pending = store.refresh();
      final joined = store.refresh();
      expect(store.nodes, isNull);
      saved.complete();
      expect(await pending, isTrue);
      expect(await joined, isTrue);
      expect(requests, 1);
      expect(writes, 1);
      initial.complete({
        'old': ['old.bilivideo.com'],
      });
      expect(await cold, updated);
      expect(await store.read(), updated);
      expect(store.regionOf('a.bilivideo.com'), 'new');
      expect(store.regionOf('old.bilivideo.com'), isNull);
    },
  );
  test('a failed asset read can retry and failed persistence retains previous labels', () async {
    var loads = 0;
    const current = {
      'old': ['a.bilivideo.com'],
    };
    final store = CdnDirectory(
      load: () async {
        if (++loads == 1) throw const FormatException();
        return current;
      },
      fetch: () async => {
        'new': ['b.bilivideo.com'],
      },
      persist: (_) async => throw StateError('failed'),
    );
    await store.preload();
    expect(await store.read(), current);
    expect(await store.refresh(), isFalse);
    expect(store.nodes, current);
    expect(store.regionOf('a.bilivideo.com'), 'old');
  });
  test('node directories are ordered, deduplicated and immutable', () {
    final parsed = CdnNodeStore.parseNodes({
      'area': ['a.bilivideo.com', 'a.bilivideo.com', 'b.bilivideo.com'],
    })!;
    expect(parsed['area'], ['a.bilivideo.com', 'b.bilivideo.com']);
    expect(parsed.clear, throwsUnsupportedError);
    expect(parsed['area']!.clear, throwsUnsupportedError);
  });

  group('isValidNodeHost', () {
    test('accepts bilibili media hosts', () {
      expect(
        CdnNodeStore.isValidNodeHost('cn-sh-ct-01-01.bilivideo.com'),
        true,
      );
      expect(
        CdnNodeStore.isValidNodeHost('d1--cn-gotcha204-1.bilivideo.com'),
        true,
      );
      expect(
        CdnNodeStore.isValidNodeHost('upos-hz-mirrorakam.akamaized.net'),
        true,
      );
    });

    test('rejects non-whitelisted or malformed hosts', () {
      expect(CdnNodeStore.isValidNodeHost('bilivideo.evil.com'), false);
      expect(CdnNodeStore.isValidNodeHost('evil.com'), false);
      expect(
        CdnNodeStore.isValidNodeHost('https://cn-sh.bilivideo.com'),
        false,
      );
      expect(CdnNodeStore.isValidNodeHost('cn-sh.bilivideo.com/path'), false);
      expect(CdnNodeStore.isValidNodeHost(''), false);
    });
  });

  group('parseNodes', () {
    test('keeps valid entries and drops invalid ones', () {
      final parsed = CdnNodeStore.parseNodes({
        '上海': ['cn-sh-ct-01-01.bilivideo.com', 'evil.com', 42],
        '空': ['not-a-host'],
        3: ['cn-bj-cc-03-14.bilivideo.com'],
        '北京': 'oops',
      });
      expect(parsed, {
        '上海': ['cn-sh-ct-01-01.bilivideo.com'],
      });
    });

    test('returns null when nothing valid', () {
      expect(CdnNodeStore.parseNodes(null), null);
      expect(CdnNodeStore.parseNodes(<Object?>[]), null);
      expect(
        CdnNodeStore.parseNodes({
          'a': ['evil.com'],
        }),
        null,
      );
    });
  });

  group('labels', () {
    test('parses isp and short title from host', () {
      expect(
        CdnNodeStore.nodeTitleOf('cn-sh-ct-01-01.bilivideo.com'),
        '电信 01-01',
      );
      expect(
        CdnNodeStore.nodeTitleOf('cn-sccd-cu-01-05.bilivideo.com'),
        '联通 01-05',
      );
      expect(
        CdnNodeStore.nodeTitleOf('cn-sh-office-bcache-01.bilivideo.com'),
        'B站自建 01',
      );
      expect(
        CdnNodeStore.nodeTitleOf('upos-sz-mirrorali.bilivideo.com'),
        'upos-sz-mirrorali',
      );
    });
  });

  group('sortedRegions', () {
    test('orders by upstream region order, unknown regions last', () {
      expect(
        CdnNodeStore.sortedRegions({
          '海外': ['a.bilivideo.com'],
          '未知地区': ['b.bilivideo.com'],
          '上海': ['c.bilivideo.com'],
          '北京': ['d.bilivideo.com'],
        }),
        ['北京', '上海', '海外', '未知地区'],
      );
    });
  });
}
