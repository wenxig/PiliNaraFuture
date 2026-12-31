import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart';

/// Protocol size for the small-text option, independent of screen scaling.
const smallDanmakuFontSize = 18;

/// Prefer the decimal string so Web does not lose high bits of a 64-bit ID.
String danmakuId(DanmakuElem e) => e.idStr.isNotEmpty
    ? e.idStr
    : e.id.isZero
    ? ''
    : e.id.toString();
