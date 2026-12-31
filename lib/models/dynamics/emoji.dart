import 'package:pilinarafuture/utils/parse_string.dart';

class Emoji {
  String? url;
  late num size;
  String? jumpUrl;

  Emoji.fromJson(Map<String, dynamic> json) {
    url =
        nonNullOrEmptyString(json['webp_url']) ??
        nonNullOrEmptyString(json['gif_url']) ??
        nonNullOrEmptyString(json['icon_url']);
    size = json['size'] ?? 1;
    jumpUrl = json['jump_url'];
  }
}
