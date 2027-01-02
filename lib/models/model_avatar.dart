import 'package:pilinarafuture/models/model_owner.dart';

class Avatar extends Owner {
  Pendant? pendant;
  BaseOfficialVerify? officialVerify;
  Vip? vip;

  Avatar.fromJson(Map<String, dynamic> json) : super.fromJson(json) {
    if (json['pendant'] != null) {
      pendant = Pendant.fromJson(json['pendant'] as Map<String, dynamic>);
    }
    if (json['official_verify'] != null) {
      officialVerify = BaseOfficialVerify.fromJson(
        json['official_verify'] as Map<String, dynamic>,
      );
    }
    if (json['vip'] != null) {
      vip = Vip.fromJson(json['vip'] as Map<String, dynamic>);
    }
  }
}

class Pendant {
  final String? image;

  Pendant.fromJson(Map<String, dynamic> json) : image = imageFrom(json);

  // Hive returns an untyped map. image_enhance_frame is a sprite sheet.
  static String? imageFrom(Map<Object?, Object?>? data) {
    for (final key in const ['image_enhance', 'image']) {
      final value = data?[key];
      if (value is String && value.trim().isNotEmpty) return value.trim();
    }
    return null;
  }
}

class BaseOfficialVerify {
  int? type;
  String? desc;

  BaseOfficialVerify.fromJson(Map<String, dynamic> json) {
    type = json['type'] as int?;
    desc = json['desc'] as String?;
  }
}

class Vip {
  int? type;
  late int status;
  Label? label;

  Vip.fromJson(Map<String, dynamic> json) {
    type = (json['type'] ?? json['vipType']) as int?;
    status = (json['status'] ?? json['vipStatus']) as int? ?? 0;
    if (json['label'] != null) {
      label = Label.fromJson(json['label'] as Map<String, dynamic>);
    }
  }
}

class Label {
  String? text;

  Label.fromJson(Map<String, dynamic> json) {
    text = json['text'] as String?;
  }
}
