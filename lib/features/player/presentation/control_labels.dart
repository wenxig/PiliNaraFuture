import 'package:pilinarafuture/features/player/domain/layout.dart';
import 'package:pilinarafuture/i18n/strings.dart';

extension PlayerControlLabels on PlayerLayoutControl {
  String get label => tr(labelKey);
}
