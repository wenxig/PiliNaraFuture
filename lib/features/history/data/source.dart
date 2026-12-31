import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/history/application/session.dart';
import 'package:pilinarafuture/http/user.dart';
import 'package:pilinarafuture/models_new/history/data.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';

final _sources = Expando<HistorySource>();
HistorySource get activeHistory {
  final account = activeAccounts.history;
  return _sources[account] ??= HistorySource(
    session: HistorySession(
      initial: Pref.historyPause,
      current: () => identical(account, activeAccounts.history),
      read: () => UserHttp.historyStatus(account: account),
      pause: (value) => UserHttp.pauseHistory(value, account: account),
      persist: (value) => prefs.write(K.historyPause.to(value)),
      erase: () => UserHttp.clearHistory(account: account),
      remove: (ids) => UserHttp.delHistory(ids, account: account),
    ),
    browse: (type, max, viewAt) => UserHttp.historyList(
      type: type,
      max: max,
      viewAt: viewAt,
      account: account,
    ),
    search: (pn, keyword) =>
        UserHttp.searchHistory(pn: pn, keyword: keyword, account: account),
  );
}

Future<void> syncHistoryStatus() async {
  if (activeAccounts.history.isLogin) await activeHistory.session.synchronize();
}

final class HistorySource {
  const HistorySource({
    required this.session,
    required this.browse,
    required this.search,
  });
  final HistorySession session;
  final Future<LoadingState<HistoryData>> Function(
    String type,
    int? max,
    int? viewAt,
  )
  browse;
  final Future<LoadingState<HistoryData>> Function(int page, String keyword)
  search;
}
