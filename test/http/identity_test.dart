import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/http/api.dart';
import 'package:pilinarafuture/http/constants.dart';
import 'package:pilinarafuture/http/retry_interceptor.dart';
import 'package:pilinarafuture/http/transport/origin.dart';
import 'package:pilinarafuture/models/common/account_type.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';
import 'package:pilinarafuture/utils/accounts/account_manager/account_mgr.dart';
import 'package:pilinarafuture/utils/accounts/api_type.dart';

import 'support/recording_adapter.dart';

LoginAccount _fixture(String mid) => LoginAccount(
  BiliCookieJar.fromJson({
    'buvid3': 'local',
    'DedeUserID': mid,
    'SESSDATA': 'session-$mid',
  }),
  'key-$mid',
  null,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Account active;
  late Dio dio;
  late int selections;
  late int failures;
  late RecordingAdapter adapter;

  setUp(() {
    active = _fixture('123');
    selections = failures = 0;
    adapter = RecordingAdapter((_) => ResponseBody.fromString('ok', 200));
    dio = Dio(BaseOptions(baseUrl: HttpString.apiBaseUrl))
      ..httpClientAdapter = adapter;
    dio.interceptors.addAll([
      AccountManager(
        resolve: (_) {
          selections++;
          return active;
        },
        persist: (_) async {},
        onCookieFailure: () => failures++,
      ),
      RetryInterceptor(dio, 1, 0),
    ]);
  });
  tearDown(() => dio.close(force: true));

  test('selects the same identity families as the protocol', () {
    expect(ApiType.forPath(Api.getTVCode), isNull);
    expect(ApiType.forPath(Api.heartBeat), AccountType.heartbeat);
    expect(ApiType.forPath(Api.ab2c), AccountType.heartbeat);
    expect(ApiType.forPath('/default'), AccountType.main);
    for (final path in [
      Api.searchByType,
      Api.searchAll,
      Api.searchSuggest,
      Api.liveSearch,
    ]) {
      expect(ApiType.forPath(path), AccountType.recommend);
      expect(ApiType.forPath(path, anonymous: true), isNull);
    }
    expect(ApiType.forPath(Api.likeVideo, anonymous: true), AccountType.main);
    expect(
      AccountDestination.of(Uri.parse(HttpString.appBaseUrl)),
      AccountDestination.app,
    );
  });

  test('only authenticated HTTPS origins can look up an account', () async {
    for (final url in [
      'https://i0.hdslb.com/bilibili.com/cover.jpg',
      'https://app.bilibili.com.example.invalid/path',
      'https://notbilibili.com',
      'https://www.bilibili.com:8443/path',
      'https://external@api.bilibili.com/path',
      'https://cdn.invalid/?url=https://www.bilibili.com',
      'http://www.bilibili.com',
    ]) {
      final result = await dio.get<String>(url);
      expect(result.requestOptions.extra['account'], isA<NoAccount>());
      final headers = result.requestOptions.headers;
      expect(headers.containsKey('cookie'), isFalse);
      expect(headers.containsKey('x-bili-mid'), isFalse);
      expect(headers.containsKey('x-bili-aurora-eid'), isFalse);
    }
    await dio.get<String>(
      '/no',
      options: Options(extra: const {'account': NoAccount()}),
    );
    expect(selections, 0);
    final request = (await dio.get<String>('/info')).requestOptions;
    expect(request.headers['x-bili-mid'], '123');
    expect(request.headers['cookie'], contains('SESSDATA=session-123'));
    expect(selections, 1);
  });

  test(
    'one logical read keeps its identity and custom cookie on replay',
    () async {
      final initial = active;
      dio.httpClientAdapter = adapter = RecordingAdapter((options) {
        if (adapter.requests.length == 1) {
          active = _fixture('456');
          throw DioException(
            requestOptions: options,
            type: DioExceptionType.connectionError,
          );
        }
        return ResponseBody.fromString('ok', 200);
      });
      final result = await dio.get<String>(
        '/info',
        options: Options(headers: const {'cookie': 'x-bili-gaia-vtoken=once'}),
      );
      expect(adapter.requests, hasLength(2));
      expect(selections, 1);
      expect(result.requestOptions.extra['account'], same(initial));
      for (final request in adapter.requests) {
        expect(request.headers['x-bili-mid'], '123');
        expect(
          (request.headers['cookie'] as String).split('; '),
          unorderedEquals([
            'x-bili-gaia-vtoken=once',
            'DedeUserID=123',
            'buvid3=local',
            'SESSDATA=session-123',
          ]),
        );
      }
      expect(
        (await dio.get<String>('/next')).requestOptions.extra['account'],
        same(active),
      );
    },
  );

  test(
    'a redirected response cannot set cookies for a different issuer',
    () async {
      final session = AnonymousAccount();
      await session.cookieJar.deleteAll();
      addTearDown(session.cookieJar.deleteAll);
      active = session;
      dio.httpClientAdapter = RecordingAdapter(
        (_) => ResponseBody.fromString(
          '',
          302,
          headers: {
            'location': ['https://outside.invalid/landing'],
            'set-cookie': [
              'one=1; Path=/; HttpOnly, two=2; Path=/; Domain=.bilibili.com',
              'wrong=3; Domain=.invalid; Path=/',
              'sibling=4; Domain=live.bilibili.com; Path=/',
            ],
          },
        ),
      );
      await dio.get<String>(
        '/go',
        options: Options(followRedirects: false, validateStatus: (_) => true),
      );
      Future<List<String>> cookies(String host) async => [
        for (final c in await session.cookieJar.loadForRequest(
          Uri.https(host, '/'),
        ))
          c.name,
      ];
      expect(
        await cookies('api.bilibili.com'),
        unorderedEquals(['one', 'two']),
      );
      expect(await cookies('live.bilibili.com'), ['two']);
      expect(await cookies('outside.invalid'), isEmpty);
      expect(failures, 0);
    },
  );

  test(
    'signed form uses a private copy and never mutates the caller',
    () async {
      const data = {'value': 'test'};
      final result = await dio.post<String>(
        '${HttpString.appBaseUrl}/form',
        data: data,
      );
      final sent = result.requestOptions.data as Map;
      expect(sent['value'], 'test');
      expect(sent.containsKey('sign'), isTrue);
      expect(sent['access_key'], 'key-123');
      expect(data, {'value': 'test'});
      expect(result.requestOptions.headers.containsKey('cookie'), isFalse);
    },
  );

  test(
    'an authenticated redirect is checked before each transport hop',
    () async {
      dio.httpClientAdapter = adapter = RecordingAdapter((options) {
        if (adapter.requests.length == 1) {
          return ResponseBody.fromString(
            '',
            302,
            headers: {
              'location': ['https://cdn.invalid/file'],
            },
          );
        }
        return ResponseBody.fromString('ok', 200);
      });
      final result = await dio.get<String>(
        '/go',
        options: Options(headers: const {'cookie': 'local=original'}),
      );
      expect(result.data, 'ok');
      expect(selections, 1);
      expect(adapter.requests, hasLength(2));
      final first = adapter.requests.first;
      final second = adapter.requests.last;
      expect(first.followRedirects, isFalse);
      expect(first.headers['x-bili-mid'], '123');
      expect(second.uri.host, 'cdn.invalid');
      expect(second.headers.containsKey('cookie'), isFalse);
      expect(second.headers.containsKey('x-bili-mid'), isFalse);
      expect(second.extra['account'], isA<NoAccount>());
      expect(second.extra.values, isNot(contains(active)));
    },
  );
}
