import 'package:pilinarafuture/utils/extension/iterable_ext.dart';

class FormatItem {
  FormatItem({
    this.quality,
    this.format,
    this.newDesc,
    this.displayDesc,
    this.codecs,
  });

  int? quality;
  String? format;
  String? newDesc;
  String? displayDesc;
  List<String>? codecs;

  FormatItem.fromJson(Map<String, dynamic> json) {
    quality = json['quality'] as int?;
    format = json['format'] as String?;
    newDesc = json['new_description'] as String?;
    displayDesc = json['display_desc'] as String?;
    codecs = (json['codecs'] as List?)?.fromCast<String>();
  }
}
