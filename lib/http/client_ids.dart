import 'dart:convert' show ascii, base64;
import 'dart:math';

import 'package:collection/collection.dart';
import 'package:crypto/crypto.dart' show Digest;
import 'package:pilinarafuture/domain/random_text.dart';
import 'package:uuid/v4.dart';

abstract final class ClientIds {
  static final _random = Random.secure();

  static String nonce(int length) => randomText(_random, length);
  static List<int> bytes(int length) =>
      List.generate(length, (_) => _random.nextInt(256));

  static String _hexId() => Digest(bytes(16)).toString();
  static String blockUserId() => _hexId();

  static String generateBuvid() {
    final hex = _hexId().toUpperCase();
    return 'XY${hex[2]}${hex[12]}${hex[22]}$hex';
  }

  static String dynamicRequestId(int mid) =>
      '${mid}_${DateTime.now().millisecondsSinceEpoch ~/ 1000}_${_random.nextInt(9000) + 1000}';

  static List<int> _generateRandomBytes(int minLength, int maxLength) {
    return List<int>.generate(
      minLength + _random.nextInt(maxLength - minLength + 1),
      (_) => 0x26 + _random.nextInt(0x59), // dm_img_str不能有`%`
    );
  }

  static String imageParameter(int minLength, int maxLength) {
    final randomBytes = _generateRandomBytes(minLength, maxLength);
    final randomBase64 = base64.encode(randomBytes);
    return randomBase64.substring(0, randomBase64.length - 2);
  }

  static String genDeviceId({DateTime? now}) {
    // https://github.com/bilive/bilive_client/blob/2873de0532c54832f5464a4c57325ad9af8b8698/bilive/lib/app_client.ts#L62
    final time = now ?? DateTime.now();

    final List<int> bytes = [
      ...ClientIds.bytes(16),
      _dec2bcd(time.year ~/ 100),
      _dec2bcd(time.year % 100),
      _dec2bcd(time.month),
      _dec2bcd(time.day),
      _dec2bcd(time.hour),
      _dec2bcd(time.minute),
      _dec2bcd(time.second),
      ...ClientIds.bytes(8),
    ];
    final check = (bytes.sum & 0xFF).toRadixString(16).padLeft(2, '0');

    return Digest(bytes).toString() + check;
  }

  static int _dec2bcd(int dec) {
    assert(0 <= dec && dec < 100);
    return ((dec ~/ 10) << 4) | (dec % 10);
  }

  static String genBuvid3() {
    return '${const UuidV4().generate().toUpperCase()}${_random.nextInt(100000).toString().padLeft(5, "0")}infoc';
  }

  static String genAuroraEid(int uid) {
    if (uid == 0) {
      return '';
    }

    final midByte = ascii.encode(uid.toString());

    const key = 'ad1va46a7lza';
    for (int i = 0; i < midByte.length; i++) {
      midByte[i] ^= key.codeUnitAt(i % key.length);
    }

    String base64Encoded = base64.encode(midByte).replaceAll('=', '');

    return base64Encoded;
  }

  // https://github.com/SocialSisterYi/bilibili-API-collect/blob/master/grpc_api/readme.md#x-bili-trace-id-生成算法
  static String genTraceId() {
    final randomTraceId = StringBuffer(nonce(24));

    final ts = (DateTime.now().millisecondsSinceEpoch ~/ 1000) >> 8;

    randomTraceId
      ..write((ts & 0xFFFFFF).toRadixString(16).padLeft(6, '0'))
      ..write(nonce(2));

    return '${randomTraceId.toString()}:${randomTraceId.toString().substring(16, 32)}:0:0';
  }
}
