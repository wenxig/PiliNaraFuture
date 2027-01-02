import 'package:pilinarafuture/domain/enum_with_label.dart';
import 'package:pilinarafuture/i18n/strings.dart';

enum ArchiveOrderTypeApp with EnumWithLabel {
  pubdate('models.archiveOrderTypeApp.pubdate'),
  click('models.archiveOrderTypeApp.click');

  @override
  String get label => tr(_labelKey);
  final String _labelKey;
  const ArchiveOrderTypeApp(this._labelKey);
}
