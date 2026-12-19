import 'package:pilinarafuture/i18n/strings.dart';

enum FollowOrderType {
  def('', 'models.followOrderType.def'),
  attention('attention', 'models.followOrderType.attention');

  final String type;
  String get title => tr(_titleKey);
  final String _titleKey;

  const FollowOrderType(this.type, this._titleKey);
}
