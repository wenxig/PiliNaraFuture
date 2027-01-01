import 'dart:convert';

import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart';

/// Protocol size for the small-text option, independent of screen scaling.
const smallDanmakuFontSize = 18;

/// Prefer the decimal string so Web does not lose high bits of a 64-bit ID.
String danmakuId(DanmakuElem e) => e.idStr.isNotEmpty
    ? e.idStr
    : e.id.isZero
    ? ''
    : e.id.toString();

/// Archive reads and interactive playback must agree on when an advanced
/// cue leaves the screen, even for malformed user-supplied payloads.
List<dynamic>? specialArguments(String content) {
  try {
    final raw = jsonDecode(content.replaceAll('\n', r'\n'));
    return raw is List && raw.length >= 5 ? raw : null;
  } on FormatException {
    return null;
  }
}

int? specialEndMs(DanmakuElem element) {
  if (element.mode != 7) return null;
  final args = specialArguments(element.content);
  if (args == null) return null;
  final seconds = double.tryParse(args[3].toString());
  if (seconds == null || !seconds.isFinite || seconds <= 0 || seconds >= 1e9) {
    return null;
  }
  return element.progress + (seconds * 1000).ceil();
}
