import 'package:pilinarafuture/utils/accounts/account.dart';

LoginAccount fixtureAccount([int id = 21]) => LoginAccount(
  BiliCookieJar.fromJson({
    'DedeUserID': id.toString(),
    'bili_jct': 'csrf-fixture',
    'SESSDATA': 'session-fixture',
  }),
  null,
  null,
  null,
  'test',
);
