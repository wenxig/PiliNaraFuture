import 'package:pilinarafuture/i18n/strings.dart';

enum LaterViewType {
  all(0, 'models.laterViewType.all'),
  unfinished(2, 'models.laterViewType.unfinished');

  final int type;
  String get title => tr(_titleKey);
  final String _titleKey;
  const LaterViewType(this.type, this._titleKey);
}
