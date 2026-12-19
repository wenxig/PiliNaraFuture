import 'package:pilinarafuture/i18n/strings.dart';

enum WebpPreset {
  none('none', 'player.webpPreset.none.name', 'player.webpPreset.none.desc'),
  def('default', 'player.webpPreset.def.name', 'player.webpPreset.def.desc'),
  picture(
    'picture',
    'player.webpPreset.picture.name',
    'player.webpPreset.picture.desc',
  ),
  photo(
    'photo',
    'player.webpPreset.photo.name',
    'player.webpPreset.photo.desc',
  ),
  drawing(
    'drawing',
    'player.webpPreset.drawing.name',
    'player.webpPreset.drawing.desc',
  ),
  icon('icon', 'player.webpPreset.icon.name', 'player.webpPreset.icon.desc'),
  text('text', 'player.webpPreset.text.name', 'player.webpPreset.text.desc');

  final String flag;
  String get name => tr(_nameKey);
  final String _nameKey;
  String get desc => tr(_descKey);
  final String _descKey;

  const WebpPreset(this.flag, this._nameKey, this._descKey);
}
