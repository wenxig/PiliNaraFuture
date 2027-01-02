/// An opaque color in the six-digit format used in preferences and text fields.
extension type const Rgb24._(int value) {
  factory Rgb24.fromArgb(int color) => Rgb24._(color & 0xffffff);
  static final _valid = RegExp(r'^[0-9a-fA-F]{6}$');
  static Rgb24? tryParse(String hex) =>
      _valid.hasMatch(hex) ? Rgb24._(int.parse(hex, radix: 16)) : null;

  String get hex => value.toRadixString(16).padLeft(6, '0');
  int get argb => value | 0xff000000;
  int operator [](ColorChannel channel) => (value >> channel.shift) & 0xff;
  Rgb24 withChannel(ColorChannel channel, int next) {
    RangeError.checkValueInInterval(next, 0, 255, 'next');
    return Rgb24._(
      (value & ~(0xff << channel.shift)) | (next << channel.shift),
    );
  }
}

enum ColorChannel {
  red('R', 16),
  green('G', 8),
  blue('B', 0);

  const ColorChannel(this.label, this.shift);
  final String label;
  final int shift;
}
