import 'package:pilinarafuture/models/common/enum_with_label.dart';

enum ShortsBackgroundMode with EnumWithLabel {
  blurredCover('封面高斯模糊'),
  black('纯黑色');

  const ShortsBackgroundMode(this.label);

  @override
  final String label;
}
