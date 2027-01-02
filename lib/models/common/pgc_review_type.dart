import 'package:pilinarafuture/i18n/strings.dart';

enum PgcReviewType {
  long(labelKey: 'models.pgcReviewType.long'),
  short(labelKey: 'models.pgcReviewType.short');

  String get label => tr(_labelKey);
  final String _labelKey;
  const PgcReviewType({required this._labelKey});
}

enum PgcReviewSortType {
  def('models.pgcReviewSortType.def', 0),
  latest('models.pgcReviewSortType.latest', 1);

  final int sort;
  String get label => tr(_labelKey);
  final String _labelKey;
  const PgcReviewSortType(this._labelKey, this.sort);
}
