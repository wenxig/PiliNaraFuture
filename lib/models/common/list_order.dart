import 'package:pilinarafuture/i18n/strings.dart';

import 'package:pilinarafuture/models/common/enum_with_label.dart';

enum ListOrder implements EnumWithLabel {
  asc('models.listOrder.asc'),
  desc('models.listOrder.desc'),
  shuffle('models.listOrder.shuffle');

  @override
  String get label => tr(_labelKey);
  final String _labelKey;
  const ListOrder(this._labelKey);

  ListOrder get next => values[(index + 1) % values.length];

  bool get isShuffle => this == shuffle;
  bool get isDesc => this == desc;
}
