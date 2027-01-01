import 'dart:math';

import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/interactions/application/item_actions.dart';
import 'package:pilinarafuture/models/dynamics/result.dart';

final class PostStatistics {
  PostStatistics({AccountSelection? accounts})
    : likes = ItemActions(accounts: accounts),
      reposts = ItemActions(accounts: accounts);

  final ItemActions<String, DynamicStat> likes;
  final ItemActions<String, DynamicStat> reposts;

  /// A later snapshot may already show the confirmed state. Apply the
  /// transition to each copy only if it still needs it.
  static void setLiked(DynamicStat stat, bool next) {
    if ((stat.status ?? false) == next) return;
    stat
      ..status = next
      ..count = max(0, (stat.count ?? 0) + (next ? 1 : -1));
  }

  static void reposted(DynamicStat stat) {
    stat.count = (stat.count ?? 0) + 1;
  }
}
