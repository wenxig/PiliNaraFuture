import 'package:pilinarafuture/domain/enum_with_label.dart';
import 'package:pilinarafuture/i18n/strings.dart';

enum ArchiveOrderTypeWeb with EnumWithLabel {
  pubdate('models.archiveOrderTypeWeb.pubdate'),
  click('models.archiveOrderTypeWeb.click'),
  stow('models.archiveOrderTypeWeb.stow');

  @override
  String get label => tr(_labelKey);
  final String _labelKey;
  const ArchiveOrderTypeWeb(this._labelKey);
}
