import 'dart:async';

import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/dialog/dialog.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/search/data/history.dart';
import 'package:pilinarafuture/http/search.dart';
import 'package:pilinarafuture/http/transport/request_slot.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/search/suggest.dart';
import 'package:pilinarafuture/models_new/search/search_rcmd/data.dart';
import 'package:pilinarafuture/models_new/search/search_trending/data.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/runtime/debounce.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/app_scheme.dart';
import 'package:pilinarafuture/utils/extension/get_ext.dart';
import 'package:pilinarafuture/utils/extension/string_ext.dart';
import 'package:pilinarafuture/utils/id_utils.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';

class BaseSearchController extends GetxController {
  late final Signal<LoadingState<SearchTrendingData>> trendingState;

  final recordSearchHistory = signal(Pref.recordSearchHistory);
  final searchSuggestion = Pref.searchSuggestion;
  final enableTrending = Pref.enableTrending;
  final enableSearchRcmd = Pref.enableSearchRcmd;

  @override
  void onInit() {
    super.onInit();

    if (enableTrending) {
      trendingState = signal(LoadingState<SearchTrendingData>.loading());
      queryTrendingList();
    }
  }

  // 获取热搜关键词
  final _trending = RequestSlot();
  Future<void> queryTrendingList() => _trending.run((attempt) async {
    final trending = await SearchHttp.searchTrending(
      limit: 10,
      cancelToken: attempt.token,
    );
    if (attempt.current) trendingState.value = trending;
  });

  @override
  void onClose() {
    _trending.close();
    super.onClose();
  }
}

class SSearchController extends GetxController {
  late final _input = Debouncer<String>(onValueChanged);
  SSearchController(this.tag, this.initialText, this.hintText);
  final String? initialText;
  final String tag;

  final searchFocusNode = FocusNode();
  final controller = TextEditingController();
  final _baseCtr = Get.putOrFind(BaseSearchController.new);

  String? hintText;

  int initIndex = 0;

  // uid
  final Signal<bool> showUidBtn = signal(false);

  // history
  Signal<bool> get recordSearchHistory => _baseCtr.recordSearchHistory;

  final _suggestions = RequestSlot();
  final _recommendations = RequestSlot();

  // suggestion
  bool get searchSuggestion => _baseCtr.searchSuggestion;
  late final ListSignal<SearchSuggestItem> searchSuggestList;

  // trending
  bool get enableTrending => _baseCtr.enableTrending;
  Signal<LoadingState<SearchTrendingData>> get trendingState =>
      _baseCtr.trendingState;

  // rcmd
  bool get enableSearchRcmd => _baseCtr.enableSearchRcmd;
  late final Signal<LoadingState<SearchRcmdData>> recommendData;

  Future<void> Function() get queryTrendingList => _baseCtr.queryTrendingList;

  @override
  void onInit() {
    super.onInit();
    final text = initialText;
    if (text != null) {
      controller.text = text;
    }

    if (searchSuggestion) {
      searchSuggestList = ListSignal(<SearchSuggestItem>[]);
      if (text != null) onValueChanged(text);
    }

    if (enableSearchRcmd) {
      recommendData = signal(LoadingState<SearchRcmdData>.loading());
      queryRecommendList();
    }
  }

  void validateUid() {
    showUidBtn.value = IdUtils.digitOnlyRegExp.hasMatch(controller.text);
  }

  void _clearSuggestions() {
    _input.cancel();
    _suggestions.invalidate();
    if (searchSuggestion) searchSuggestList.clear();
  }

  void onChange(String value) {
    validateUid();
    _clearSuggestions();
    if (searchSuggestion && value.isNotEmpty) _input.schedule(value);
  }

  void onClear() {
    if (controller.value.text != '') {
      controller.clear();
      _clearSuggestions();
      searchFocusNode.requestFocus();
      showUidBtn.value = false;
    } else {
      Get.back();
    }
  }

  // 搜索
  Future<void> submit() async {
    if (controller.text.isEmpty) {
      if (hintText.isNullOrEmpty) return;
      controller.text = hintText!;
      validateUid();
    }

    final text = controller.text;

    if (await PiliScheme.routePushFromUrl(text, selfHandle: true)) {
      return;
    }

    if (isClosed) return;
    unawaited(
      searchHistory.record(
        text,
        enabled: activeAccounts.canRecordSearch(
          enabled: recordSearchHistory.value,
        ),
      ),
    );

    searchFocusNode.unfocus();
    nav.results(text, tab: initIndex, sourceTag: tag)?.then((val) {
      if (isClosed) return;
      searchFocusNode.requestFocus();
      if (val == true && searchSuggestion) {
        onValueChanged(text);
      }
    });
  }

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
        isClosed ||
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
        searchSuggestList.value = response.tag ?? [];
      }
    }, replace: true);
  }

  void onLongSelect(String word) {
    unawaited(searchHistory.remove(word));
  }

  void onClearHistory() {
    showConfirmDialog(
      context: Get.context!,
      title: Text(tr('pages.search.controller.text_ecf53e95')),
      onConfirm: searchHistory.clear,
    );
  }

  @override
  void onClose() {
    _input.dispose();
    _suggestions.close();
    _recommendations.close();
    searchFocusNode.dispose();
    controller.dispose();
    super.onClose();
  }
}
