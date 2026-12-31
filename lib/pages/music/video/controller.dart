import 'package:flutter/widgets.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/music.dart';
import 'package:pilinarafuture/models_new/music/bgm_detail.dart';
import 'package:pilinarafuture/models_new/music/bgm_recommend_list.dart';
import 'package:pilinarafuture/presentation/page_model.dart';
import 'package:pilinarafuture/state/signals.dart';

typedef MusicRecommendArgs = ({String id, MusicDetail item});

class MusicRecommendController
    extends ListPageModel<List<BgmRecommend>?, BgmRecommend> {
  MusicRecommendController(MusicRecommendArgs input)
    : musicId = input.id,
      musicDetail = input.item;
  final String musicId;
  final MusicDetail musicDetail;

  final Signal<MusicRecommendOrderType> order = signal(
    MusicRecommendOrderType.defaultOrder,
  );
  List<BgmRecommend>? _rows;
  String _keyword = '';

  final isSearchMode = signal(false);
  final TextEditingController searchController = TextEditingController();
  final FocusNode searchFocusNode = FocusNode();

  @override
  void initialize() {
    super.initialize();
    searchController.addListener(_onSearchChanged);
    queryData();
  }

  void _onSearchChanged() {
    final text = searchController.text.trim().toLowerCase();
    if (_keyword == text) return;
    _keyword = text;
    _project();
  }

  void sort(MusicRecommendOrderType value) {
    if (value == order.peek()) return;
    order.value = value;
    _project();
  }

  @override
  void release() {
    searchController.dispose();
    searchFocusNode.dispose();
    super.release();
  }

  @override
  Future<LoadingState<List<BgmRecommend>?>> customGetData() =>
      MusicHttp.bgmRecommend(musicId);

  @override
  void applyPage(bool isRefresh, Success<List<BgmRecommend>?> response) {
    _rows = response.response;
    isEnd = true;
    _project();
  }

  /// Listening to TextEditingController also reports selection/composition.
  /// Only a new normalized query, result or sort needs a projection.
  void _project() {
    final rows = _rows;
    if (rows == null) {
      loadingState.value = const Success(null);
      return;
    }
    final sort = order.peek();
    final list = _keyword.isEmpty
        ? List.of(rows)
        : rows
              .where(
                (item) =>
                    item.title?.toLowerCase().contains(_keyword) == true ||
                    item.upNickName?.toLowerCase().contains(_keyword) == true,
              )
              .toList();
    int key(BgmRecommend item) => switch (sort) {
      .defaultOrder => 0,
      .play => item.play ?? 0,
      .danmu => item.danmu ?? 0,
      .duration => item.duration ?? 0,
    };
    if (sort != MusicRecommendOrderType.defaultOrder) {
      list.sort((a, b) => key(b).compareTo(key(a)));
    }
    loadingState.value = Success(list);
  }
}
