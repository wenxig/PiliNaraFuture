// ignore_for_file: constant_identifier_names

import 'package:pilinarafuture/i18n/strings.dart';

enum LiveContributionRankType {
  online_rank(
    'models.liveContributionRankType.online_rank',
    'contribution_rank',
  ),
  daily_rank('models.liveContributionRankType.daily_rank', 'today_rank'),
  weekly_rank(
    'models.liveContributionRankType.weekly_rank',
    'current_week_rank',
  ),
  monthly_rank(
    'models.liveContributionRankType.monthly_rank',
    'current_month_rank',
  );

  String get title => tr(_titleKey);
  final String _titleKey;
  final String sw1tch;
  const LiveContributionRankType(this._titleKey, this.sw1tch);
}
