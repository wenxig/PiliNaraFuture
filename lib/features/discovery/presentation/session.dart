import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/presentation/page_model.dart';

/// The feed, ranks and related clips all use the recommendation account.
/// Close pending work before a different account can populate the same list.
mixin RecommendationSession<R, T> on ListPageModel<R, T> {
  final _account = activeAccounts.roleRevision(.recommend);
  @override
  void initialize() {
    super.initialize();
    _account.addListener(_changed);
  }

  void _changed() {
    if (!disposed) replaceQuery();
  }

  @override
  void release() {
    _account.removeListener(_changed);
    super.release();
  }
}
