import 'package:pilinarafuture/i18n/strings.dart';

import 'package:pilinarafuture/http/api.dart';

enum PgcReviewType {
  long(labelKey: 'models.pgcReviewType.long', api: Api.pgcReviewL),
  short(labelKey: 'models.pgcReviewType.short', api: Api.pgcReviewS);

  String get label => tr(_labelKey);
  final String _labelKey;
  final String api;
  const PgcReviewType({required String labelKey, required this.api})
    : _labelKey = labelKey;
}

enum PgcReviewSortType {
  def('models.pgcReviewSortType.def', 0),
  latest('models.pgcReviewSortType.latest', 1);

  final int sort;
  String get label => tr(_labelKey);
  final String _labelKey;
  const PgcReviewSortType(this._labelKey, this.sort);
}
