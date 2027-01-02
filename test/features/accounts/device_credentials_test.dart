import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/accounts/data/device_credentials.dart';
import 'package:pilinarafuture/http/api.dart';
import 'package:pilinarafuture/http/transport/executor.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final guest = AnonymousAccount();
  late Dio dio;
  late DeviceCredentials devices;
  final rejected = <int?>[];
  setUp(() async {
    await guest.clearCookies();
    rejected.clear();
    dio = Dio();
    devices = DeviceCredentials(
      RequestExecutor(
        dio,
        resources: () => throw StateError('unexpected CDN request'),
      ),
      guest,
      now: () => DateTime.fromMillisecondsSinceEpoch(123456),
      onRejected: (status) async => rejected.add(status),
    );
  });
  tearDown(() => dio.close(force: true));

  test(
    'a reset during guest negotiation ignores the delayed old response',
    () async {
      final started = Completer<void>();
      final allow = Completer<void>();
      var calls = 0;
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) async {
            expect(options.path, Api.guestIdentity);
            expect(options.extra['account'], isA<NoAccount>());
            final number = ++calls;
            if (number == 1) {
              started.complete();
              await allow.future;
            }
            handler.resolve(
              Response(
                requestOptions: options,
                data: {
                  'code': 0,
                  'data': {'b_3': 'third-$number', 'b_4': 'fourth-$number'},
                },
              ),
            );
          },
        ),
      );
      final first = devices.refreshGuest();
      await started.future;
      await devices.refreshGuest(reset: true);
      allow.complete();
      await first;
      expect(guest.cookieJar.toJson(), {
        'buvid3': 'third-2',
        'buvid4': 'fourth-2',
        'b_nut': '123',
      });
    },
  );
  test('malformed cookies never replace a usable guest identity', () async {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          handler.resolve(
            Response(
              requestOptions: options,
              data: {
                'code': 0,
                'data': {'b_3': 'new', 'b_4': false},
              },
            ),
          );
        },
      ),
    );
    await devices.refreshGuest();
    final initial = guest.cookieJar.toJson();
    expect(initial.keys, ['buvid3']);
    expect(initial['buvid3'], isNotEmpty);
    await devices.refreshGuest();
    expect(guest.cookieJar.toJson(), initial);
  });
  test(
    'activation is shared for one login, never across replacements',
    () async {
      LoginAccount login() => LoginAccount(
        BiliCookieJar.fromJson({
          'DedeUserID': '42',
          'bili_jct': 'test',
          'SESSDATA': 'fixture',
        }),
        null,
        null,
        {},
        'local',
      );
      final first = login(), replacement = login();
      final sent = <Object?>[];
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            expect(options.path, Api.activateBuvidApi);
            expect(options.method, 'POST');
            sent.add(options.extra['account']);
            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'code': sent.length == 1 ? -1 : 0,
                },
              ),
            );
          },
        ),
      );
      await devices.activate(guest);
      await Future.wait([devices.activate(first), devices.activate(first)])
          .timeout(const Duration(seconds: 3));
      expect(rejected, [200]);
      await devices.activate(first);
      await devices.activate(first);
      await devices.activate(replacement);
      expect(sent, hasLength(3));
      expect(sent[1], same(first));
      expect(sent.last, same(replacement));
      final headers = first.grpcHeaders;
      expect(headers, same(first.grpcHeaders));
      first.buvid = 'replacement';
      expect(first.grpcHeaders, isNot(same(headers)));
    },
  );
}
