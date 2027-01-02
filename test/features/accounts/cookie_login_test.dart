import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/data/cookie_login.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';

void main() {
  const fields = {
    'DedeUserID': '17',
    'bili_jct': 'test',
    'SESSDATA': 'fixture',
  };
  test('optional invalid pairs are skipped and duplicate names take the last nonempty value', () {
    final parsed = CookieLogin.parse(
      ' =ignored;DedeUserID=17; bili_jct=test;SESSDATA=old; SESSDATA=fixture; other; empty=;',
    );
    expect(parsed, fields);
  });
  test('incomplete browser states are never submitted', () async {
    final login = CookieLogin(
      check: (_) async => fail('checking an incomplete login'),
    );
    for (final key in fields.keys) {
      final result = await login.verify({...fields}..remove(key));
      expect(result, const Failure(null, kind: FailureKind.malformed));
    }
  });
  test('verification only returns the captured candidate without changing the source', () async {
    final pending = Completer<LoadingState<void>>();
    final editable = {...fields};
    final login = CookieLogin(
      check: (header) {
        expect(header, 'DedeUserID=17; bili_jct=test; SESSDATA=fixture');
        return pending.future;
      },
    );
    final result = login.verify(editable);
    editable['DedeUserID'] = '18';
    pending.complete(const Success(null));
    final account = (await result).data;
    expect(account.mid, 17);
    final received = account.cookieJar.toJson();
    expect(received.remove('buvid3'), isNotEmpty);
    expect(received, fields);
  });
  test(
    'errors do not retain request text or raw verification responses',
    () async {
      for (final source in [
        CookieLogin(check: (header) async => throw StateError(header)),
        CookieLogin(check: (header) async => Failure(header, code: 101)),
      ]) {
        final failure = await source.verify(fields) as Failure;
        expect(failure.errMsg, isNull);
        expect(failure.toString(), isNot(contains('fixture')));
      }
    },
  );
}
