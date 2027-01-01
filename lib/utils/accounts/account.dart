import 'dart:async';

import 'package:cookie_jar/cookie_jar.dart';
import 'package:hive_ce/hive.dart';

import 'package:pilinarafuture/common/constants.dart';
import 'package:pilinarafuture/http/client_ids.dart';
import 'package:pilinarafuture/models/common/account_type.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/storage/boxes.dart';
import 'package:pilinarafuture/utils/accounts/grpc_headers.dart';

sealed class Account {
  Map<String, dynamic>? toJson() => null;

  Set<AccountType> get type;

  String? get accessKey;

  DefaultCookieJar get cookieJar;

  String get csrf;

  Map<String, String> get headers;

  Map<String, String>? _grpc;
  Map<String, String> get grpcHeaders =>
      _grpc ??= GrpcHeaders.newHeaders(buvid: buvid, accessKey: accessKey);

  bool get isLogin;

  int get mid;

  String? get refresh;

  set buvid(String value);
  String get buvid;
}

@HiveType(typeId: 9)
class LoginAccount extends Account {
  @override
  final bool isLogin = true;
  @override
  @HiveField(0)
  final DefaultCookieJar cookieJar;
  @override
  @HiveField(1)
  final String? accessKey;
  @override
  @HiveField(2)
  final String? refresh;
  @override
  @HiveField(3)
  final Set<AccountType> type;

  late String _buvid = AnonymousAccount()._buvid;
  @override
  @HiveField(4)
  String get buvid => _buvid;
  @override
  set buvid(String value) {
    if (_buvid == value) return;
    _buvid = value;
    _grpc = null;
  }

  bool get isValid {
    final cookies = cookieJar.domainCookies['bilibili.com']?['/'];
    final mid = int.tryParse(cookies?['DedeUserID']?.cookie.value ?? '');
    return mid != null &&
        mid > 0 &&
        cookies?['bili_jct']?.cookie.value.isNotEmpty == true &&
        cookies?['SESSDATA']?.cookie.value.isNotEmpty == true;
  }

  @override
  late final int mid = int.parse(_midStr);

  @override
  late final Map<String, String> headers = {
    ...Constants.baseHeaders,
    'x-bili-mid': _midStr,
    'x-bili-aurora-eid': ClientIds.genAuroraEid(mid),
  };

  @override
  late final String csrf =
      cookieJar.domainCookies['bilibili.com']!['/']!['bili_jct']!.cookie.value;

  String get storageKey => _midStr;

  @override
  Map<String, dynamic>? toJson() => {
    'cookies': cookieJar.toJson(),
    'accessKey': accessKey,
    'refresh': refresh,
    'buvid': buvid,
    'type': type.map((i) => i.index).toList(),
  };

  late final String _midStr = cookieJar
      .domainCookies['bilibili.com']!['/']!['DedeUserID']!
      .cookie
      .value;

  LoginAccount(
    this.cookieJar,
    this.accessKey,
    this.refresh, [
    Set<AccountType>? type,
    String? buvid,
  ]) : type = type ?? {} {
    if (buvid != null) _buvid = buvid;
    cookieJar.setBuvid3();
  }

  factory LoginAccount.fromSession(
    Map<Object?, Object?> tokens,
    List<dynamic> cookies,
  ) {
    final account = LoginAccount(
      BiliCookieJar.fromList(cookies),
      tokens['access_token'] as String?,
      tokens['refresh_token'] as String?,
    );
    if (!account.isValid) throw const FormatException('登录信息不完整');
    return account;
  }

  factory LoginAccount.fromJson(Map<Object?, Object?> json) => LoginAccount(
    BiliCookieJar.fromJson(json['cookies'] as Map<Object?, Object?>),
    json['accessKey'] as String?,
    json['refresh'] as String?,
    (json['type'] as Iterable<Object?>?)
        ?.cast<int>()
        .map((i) => AccountType.values[i])
        .toSet(),
    json['buvid'] as String?,
  );

  @override
  int get hashCode => mid.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is LoginAccount && mid == other.mid);
}

class AnonymousAccount extends Account {
  @override
  final bool isLogin = false;
  @override
  final DefaultCookieJar cookieJar = DefaultCookieJar();
  @override
  final String? accessKey = null;
  @override
  final String? refresh = null;
  @override
  final Set<AccountType> type = {};
  @override
  final int mid = 0;
  @override
  final String csrf = '';
  @override
  final Map<String, String> headers = Constants.baseHeaders;

  late String _buvid = _loadId();

  static String _loadId() {
    final current = prefs.stored(K.buvid);
    if (current != null) return current;
    final cached = localBoxes.localCache.get(K.buvid.address);
    final value = cached is String ? cached : ClientIds.generateBuvid();
    unawaited(_storeId(value, migrating: cached is String));
    return value;
  }

  static Future<void> _storeId(String value, {required bool migrating}) async {
    await prefs.write(K.buvid.to(value));
    if (migrating && localBoxes.localCache.get(K.buvid.address) == value) {
      await localBoxes.localCache.delete(K.buvid.address);
    }
  }

  @override
  String get buvid => _buvid;
  @override
  set buvid(String value) {
    if (_buvid == value) return;
    _buvid = value;
    _grpc = null;
    prefs.write(K.buvid.to(value));
  }

  Future<void> clearCookies() {
    _grpc = null;
    return cookieJar.deleteAll();
  }

  static final _instance = AnonymousAccount._();

  AnonymousAccount._();

  factory AnonymousAccount() => _instance;

  @override
  int get hashCode => cookieJar.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AnonymousAccount && cookieJar == other.cookieJar);
}

extension BiliCookie on Cookie {
  void setBiliDomain([String domain = '.bilibili.com']) {
    this.domain = domain;
    httpOnly = false;
    path = '/';
  }
}

extension BiliCookieJar on DefaultCookieJar {
  Map<String, String> toJson() {
    final cookies = domainCookies['bilibili.com']?['/'] ?? const {};
    return {for (final i in cookies.values) i.cookie.name: i.cookie.value};
  }

  List<Cookie> toList() =>
      domainCookies['bilibili.com']?['/']?.entries
          .map((i) => i.value.cookie)
          .toList() ??
      [];

  Map<String, SerializableCookie> get _root =>
      (domainCookies['bilibili.com'] ??= {})['/'] ??= {};

  void replaceDeviceCookies(String b3, String b4, DateTime now) {
    final cookies = _root;
    for (final entry in {
      'buvid3': b3,
      'buvid4': b4,
      'b_nut': (now.millisecondsSinceEpoch ~/ 1000).toString(),
    }.entries) {
      cookies[entry.key] = SerializableCookie(
        Cookie(entry.key, entry.value)..setBiliDomain(),
      );
    }
  }

  void setBuvid3() {
    _root['buvid3'] ??= SerializableCookie(
      Cookie('buvid3', ClientIds.genBuvid3())..setBiliDomain(),
    );
  }

  static DefaultCookieJar fromJson(Map<Object?, Object?> json) =>
      DefaultCookieJar(ignoreExpires: true)
        ..domainCookies['bilibili.com'] = {
          '/': {
            for (final i in json.cast<String, String>().entries)
              i.key: SerializableCookie(
                Cookie(i.key, i.value)..setBiliDomain(),
              ),
          },
        };

  static DefaultCookieJar fromList(List<dynamic> cookies) =>
      DefaultCookieJar(ignoreExpires: true)
        ..domainCookies['bilibili.com'] = {
          '/': {
            for (final i in cookies.cast<Map<Object?, Object?>>())
              i['name'] as String: SerializableCookie(
                Cookie(i['name'] as String, i['value'] as String)
                  ..setBiliDomain(),
              ),
          },
        };
}

/// Opt this request out of every account and cookie store.
final class NoAccount {
  const NoAccount();
}
