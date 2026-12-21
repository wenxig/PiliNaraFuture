import 'package:pilinarafuture/i18n/strings.dart';

enum DmBlockType {
  keyword('models.dmBlockType.keyword'),
  regex('models.dmBlockType.regex'),
  uid('models.dmBlockType.uid');

  String get label => tr(_labelKey);
  final String _labelKey;
  const DmBlockType(this._labelKey);
}
