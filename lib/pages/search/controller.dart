import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/search/data/history.dart';
import 'package:pilinarafuture/http/search.dart';
import 'package:pilinarafuture/http/transport/request_slot.dart';
import 'package:pilinarafuture/models/search/suggest.dart';
import 'package:pilinarafuture/models_new/search/search_rcmd/data.dart';
import 'package:pilinarafuture/models_new/search/search_trending/data.dart';
import 'package:pilinarafuture/routes/search/results/params.dart';
import 'package:pilinarafuture/runtime/debounce.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/extension/string_ext.dart';
import 'package:pilinarafuture/utils/id_utils.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';

final class SearchInputModel extends ViewModel {
  SearchInputModel(
    this.initialText,
    this.hintText, {
    required this.routeLink,
    required this.showResults,
  });
  final Future<bool> Function(String text) routeLink;
  final Future<bool?>? Function(String text, SearchOrigin origin) showResults;
  final String? initialText;
  final String? hintText;
  final origin = SearchOrigin();
  final searchFocusNode = FocusNode();
  final controller = TextEditingController();
  final showUidBtn = signal(false);
  final _suggestions = RequestSlot();
  final _recommendations = RequestSlot();
  late final _input = Debouncer<String>(onValueChanged);
  final suggestions = signal<List<SearchSuggestion>>(const []);
  late final Signal<LoadingState<SearchRcmdData>> recommendData;
  StreamSubscription<bool>? _historySetting;
  final _submission = RequestSlot();
  late final Signal<LoadingState<SearchTrendingData>> trendingState;

  final recordSearchHistory = signal(Pref.recordSearchHistory);
  final searchSuggestion = Pref.searchSuggestion;
  final enableTrending = Pref.enableTrending;
  final enableSearchRcmd = Pref.enableSearchRcmd;

  final _trending = RequestSlot();
  Future<void> queryTrendingList() => _trending.run((attempt) async {
    final trending = await SearchHttp.searchTrending(
      limit: 10,
      cancelToken: attempt.token,
    );
    if (attempt.current) trendingState.value = trending;
  });

  @override
  void initialize() {
    super.initialize();
    activeAccounts.searchRevision.addListener(_searchChanged);
    _historySetting = prefs.watch(K.recordSearchHistory).listen((enabled) {
      if (!disposed) recordSearchHistory.value = enabled;
    });
    if (enableTrending) {
      trendingState = signal(LoadingState<SearchTrendingData>.loading());
      queryTrendingList();
    }
    final text = initialText;
    if (text != null) {
      controller.text = text;
      validateUid();
    }

    if (searchSuggestion && text != null) onValueChanged(text);

    if (enableSearchRcmd) {
      recommendData = signal(LoadingState<SearchRcmdData>.loading());
      queryRecommendList();
    }
  }

  void _searchChanged() {
    if (disposed) return;
    _clearSuggestions();
    if (searchSuggestion &&
        controller.text.isNotEmpty &&
        searchFocusNode.hasFocus) {
      _input.schedule(controller.text);
    }
    if (enableTrending) {
      _trending.invalidate();
      trendingState.value = LoadingState.loading();
      queryTrendingList();
    }
    if (enableSearchRcmd) {
      _recommendations.invalidate();
      recommendData.value = LoadingState.loading();
      queryRecommendList();
    }
  }

  void validateUid() {
    showUidBtn.value = IdUtils.digitOnlyRegExp.hasMatch(controller.text);
  }

  void _clearSuggestions() {
    _submission.invalidate();
    _input.cancel();
    _suggestions.invalidate();
    if (searchSuggestion) suggestions.value = const [];
  }

  void onChange(String value) {
    validateUid();
    _clearSuggestions();
    if (searchSuggestion && value.isNotEmpty) _input.schedule(value);
  }

  bool clearInput() {
    if (controller.text.isEmpty) return false;
    controller.clear();
    _clearSuggestions();
    searchFocusNode.requestFocus();
    showUidBtn.value = false;
    return true;
  }

  Future<void> toggleHistory() =>
      prefs.write(K.recordSearchHistory.to(!prefs.read(K.recordSearchHistory)));

  Future<void> submit() => _submission.run((attempt) async {
    if (controller.text.isEmpty) {
      if (hintText.isNullOrEmpty) return;
      controller.text = hintText!;
      validateUid();
    }
    final text = controller.text;
    final actor = activeAccounts.main;
    if (await routeLink(text)) return;
    if (!attempt.current || controller.text != text) return;
    if (identical(actor, activeAccounts.main)) {
      unawaited(
        searchHistory.record(
          text,
          enabled: activeAccounts.canRecordSearch(
            enabled: prefs.read(K.recordSearchHistory),
          ),
        ),
      );
    }
    _input.cancel();
    _suggestions.invalidate();
    searchFocusNode.unfocus();
    final edit = await showResults(text, origin);
    if (!attempt.current) return;
    searchFocusNode.requestFocus();
    if (edit == true && searchSuggestion) await onValueChanged(text);
  });

  Future<void> queryRecommendList() => _recommendations.run((attempt) async {
    final result = await SearchHttp.searchRecommend(cancelToken: attempt.token);
    if (attempt.current) recommendData.value = result;
  });

  void onClickKeyword(String keyword) {
    controller.text = keyword;
    validateUid();

    _clearSuggestions();
    submit();
  }

  Future<void> onValueChanged(String value) async {
    if (!searchSuggestion ||
        disposed ||
        value != controller.text ||
        value.isEmpty) {
      return;
    }
    await _suggestions.run((attempt) async {
      final result = await SearchHttp.searchSuggest(
        term: value,
        cancelToken: attempt.token,
      );
      if (!attempt.current || value != controller.text) return;
      if (result case Success(:final response)) {
        suggestions.value = response.items;
      }
    }, replace: true);
  }

  void onLongSelect(String word) {
    unawaited(searchHistory.remove(word));
  }

  @override
  void release() {
    activeAccounts.searchRevision.removeListener(_searchChanged);
    _historySetting?.cancel();
    _submission.close();
    _trending.close();
    _input.dispose();
    _suggestions.close();
    _recommendations.close();
    searchFocusNode.dispose();
    controller.dispose();
    super.release();
  }
}
