/// Index and name are part of the stored preference and existing backups.
/// Append new options only. Old versions stored the same 17 indices.
enum PageMotion {
  fade,
  fadeIn,
  rightToLeft,
  leftToRight,
  upToDown,
  downToUp,
  rightToLeftWithFade,
  leftToRightWithFade,
  zoom,
  topLevel,
  noTransition,
  cupertino,
  cupertinoDialog,
  size,
  circularReveal,
  native,
  sharedAxis;

  static PageMotion fromIndex(int? index) =>
      index != null && index >= 0 && index < values.length
      ? values[index]
      : native;
}
