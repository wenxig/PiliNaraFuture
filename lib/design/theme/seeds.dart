import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/i18n/strings.dart';

/// Preset indices are part of existing settings and backups. Only append.
enum SeedPreset {
  defaultGreen(Color(0xFF5CB67B), 'models.themeColor.defaultGreen'),
  pink(Color(0xFFFF7299), 'models.themeColor.pink'),
  red(Colors.red, 'models.themeColor.red'),
  orange(Colors.orange, 'models.themeColor.orange'),
  amber(Colors.amber, 'models.themeColor.amber'),
  yellow(Colors.yellow, 'models.themeColor.yellow'),
  lime(Colors.lime, 'models.themeColor.lime'),
  lightGreen(Colors.lightGreen, 'models.themeColor.lightGreen'),
  green(Colors.green, 'models.themeColor.green'),
  teal(Colors.teal, 'models.themeColor.teal'),
  cyan(Colors.cyan, 'models.themeColor.cyan'),
  lightBlue(Colors.lightBlue, 'models.themeColor.lightBlue'),
  blue(Colors.blue, 'models.themeColor.blue'),
  indigo(Colors.indigo, 'models.themeColor.indigo'),
  purple(Colors.purple, 'models.themeColor.purple'),
  deepPurple(Colors.deepPurple, 'models.themeColor.deepPurple'),
  blueGrey(Colors.blueGrey, 'models.themeColor.blueGrey'),
  brown(Colors.brown, 'models.themeColor.brown'),
  grey(Colors.grey, 'models.themeColor.grey');

  const SeedPreset(this.color, this._label);

  final Color color;
  final String _label;
  String get label => tr(_label);
}

/// The stored integer is either a palette index or an ARGB value.
extension type const ThemeSeed(int stored) {
  bool get custom => stored < 0 || stored >= SeedPreset.values.length;
  Color get color => custom ? Color(stored) : SeedPreset.values[stored].color;
}
