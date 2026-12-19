import 'package:pilinarafuture/i18n/strings.dart';

enum ActionType {
  skip('models.actionType.skip'),
  mute('models.actionType.mute'),
  full('models.actionType.full'),
  poi('models.actionType.poi');

  String get title => tr(_titleKey);
  final String _titleKey;
  const ActionType(this._titleKey);
}
