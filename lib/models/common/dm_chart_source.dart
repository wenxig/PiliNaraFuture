import 'package:pilinarafuture/i18n/strings.dart';

import 'package:pilinarafuture/models/common/enum_with_label.dart';

/// Source used for the high-energy/danmaku-density progress chart.
enum DmChartSource with EnumWithLabel {
  disabled('models.dmChartSource.disabled'),
  officialFirst('models.dmChartSource.officialFirst'),
  danmakuDensity('models.dmChartSource.danmakuDensity'),
  officialOnly('models.dmChartSource.officialOnly');

  @override
  String get label => tr(_labelKey);
  final String _labelKey;
  const DmChartSource(this._labelKey);

  String get desc => switch (this) {
    disabled => tr('models.dmChartSource.disabled.description'),
    officialFirst => tr('models.dmChartSource.officialFirst.description'),
    danmakuDensity => tr('models.dmChartSource.danmakuDensity.description'),
    officialOnly => tr('models.dmChartSource.officialOnly.description'),
  };

  bool get enableOfficial => switch (this) {
    officialFirst || officialOnly => true,
    _ => false,
  };

  bool get enableLocalDensity => switch (this) {
    officialFirst || danmakuDensity => true,
    _ => false,
  };

  bool get isEnabled => this != disabled;
}
