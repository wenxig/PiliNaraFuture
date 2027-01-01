import 'package:pilinarafuture/utils/parse_string.dart';

class Emoji {
  String? url;
  late num size;
  String? jumpUrl;

  Emoji.fromJson(Map<String, dynamic> json) {
    url =
        nonNullOrEmptyString(json['webp_url'] as String?) ??
        nonNullOrEmptyString(json['gif_url'] as String?) ??
        nonNullOrEmptyString(json['icon_url'] as String?);
    size = json['size'] as num? ?? 1;
    jumpUrl = json['jump_url'] as String?;
  }
}
