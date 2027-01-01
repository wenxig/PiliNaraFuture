import 'package:pilinarafuture/models/model_avatar.dart';
import 'package:pilinarafuture/utils/parse_int.dart';

class UpItem {
  String? pendantImage;
  String? face;
  bool? hasUpdate;
  late int mid;
  String? uname;

  UpItem({
    this.pendantImage,
    this.face,
    this.hasUpdate,
    required this.mid,
    this.uname,
  });

  UpItem.fromJson(Map<String, dynamic> json) {
    pendantImage = Pendant.imageFrom(json['pendant'] as Map<Object?, Object?>?);
    face = json['face'] as String?;
    hasUpdate = json['has_update'] as bool?;
    mid = safeToInt(json['mid']) ?? 0;
    uname = json['uname'] as String?;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is UpItem && mid == other.mid;

  @override
  int get hashCode => mid.hashCode;
}
