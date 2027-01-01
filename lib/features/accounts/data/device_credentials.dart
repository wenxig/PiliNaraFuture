import 'dart:convert';

import 'package:dio/dio.dart';

import 'package:pilinarafuture/domain/in_flight.dart';
import 'package:pilinarafuture/http/api.dart';
import 'package:pilinarafuture/http/client_ids.dart';
import 'package:pilinarafuture/http/transport/executor.dart';
import 'package:pilinarafuture/http/transport/response.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';

/// Device negotiation belongs to the transport session. Reading an account
/// never starts a request. A replaced login has its own activation lifetime.
final class DeviceCredentials {
  DeviceCredentials(
    this._client,
    this._guest, {
    required this._onRejected,
    this._now = DateTime.now,
  });

  final RequestExecutor _client;
  final AnonymousAccount _guest;
  final Future<void> Function(int?) _onRejected;
  final DateTime Function() _now;
  final _active = Expando<bool>();
  final _activations = InFlight<LoginAccount, void>.identity();
  int _revision = 0;

  Future<void> refreshGuest({bool reset = false}) async {
    final revision = ++_revision;
    if (reset) await _guest.clearCookies();
    if (revision != _revision) return;
    final result = await _client.get(
      Api.guestIdentity,
      options: Options(extra: const {'account': NoAccount()}),
    );
    if (revision != _revision) return;
    final values = result
        .payload(
          (Map<String, dynamic> data) =>
              (data['b_3'] as String, data['b_4'] as String),
        )
        .dataOrNull;
    if (values case (final b3, final b4) when b3.isNotEmpty && b4.isNotEmpty) {
      _guest.cookieJar.replaceDeviceCookies(b3, b4, _now());
    } else {
      _guest.cookieJar.setBuvid3();
    }
  }

  Future<void> activate(Account account) {
    if (account is! LoginAccount || _active[account] == true) {
      return Future.value();
    }
    return _activations.run(account, () => _activate(account));
  }

  Future<void> _activate(LoginAccount account) async {
    final String randPngEnd = base64.encode([
      ...ClientIds.bytes(32),
      0,
      0,
      0,
      0,
      73,
      69,
      78,
      68,
      ...ClientIds.bytes(4),
    ]);

    final jsonData = json.encode({
      '3064': 1,
      '39c8': '333.1387.fp.risk',
      '3c43': {
        'adca': 'Linux',
        'bfe9': randPngEnd.substring(randPngEnd.length - 50),
      },
    });

    final response = await _client.post(
      Api.activateBuvidApi,
      data: {'payload': jsonData},
      options: Options(
        extra: {'account': account},
        contentType: Headers.jsonContentType,
      ),
    );

    if (response.acknowledge().isSuccess) {
      _active[account] = true;
    } else if (response is! TransportFailure) {
      await _onRejected(response.statusCode);
    }
  }
}
