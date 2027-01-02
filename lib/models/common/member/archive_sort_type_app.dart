import 'package:pilinarafuture/domain/enum_with_label.dart';
import 'package:pilinarafuture/i18n/strings.dart';

enum ArchiveSortTypeApp with EnumWithLabel {
  desc('models.archiveSortTypeApp.desc'),
  asc('models.archiveSortTypeApp.asc');

  @override
  String get label => tr(_labelKey);
  final String _labelKey;
  const ArchiveSortTypeApp(this._labelKey);
}
