import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/people/application/creator_videos.dart';
import 'package:pilinarafuture/http/member.dart';
import 'package:pilinarafuture/http/transport/request_slot.dart';
import 'package:pilinarafuture/models/common/member/archive_order_type_app.dart';
import 'package:pilinarafuture/models/member/info.dart';
import 'package:pilinarafuture/models_new/space/space_archive/data.dart';
import 'package:pilinarafuture/models_new/space/space_archive/item.dart';
import 'package:pilinarafuture/presentation/page_model.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/extension/scroll_controller_ext.dart';

class CreatorVideoController
    extends ListPageModel<SpaceArchiveData, SpaceArchiveItem> {
  CreatorVideoController({required this.mid, required this._aid});
  final int mid;
  final account = activeAccounts.main;
  final userState = signal(LoadingState<MemberInfoModel>.loading());
  final userStat = MapSignal(<String, dynamic>{});
  final _profile = RequestSlot();
  final _videos = CreatorVideos();
  ArchiveDirection _direction = .around;
  String _aid;
  ArchiveOrderTypeApp order = .pubdate;
  int? get count => _videos.count;
  bool get hasPrev => _videos.hasPrevious;
  bool get hasNext => _videos.hasNext;
  bool get current => !disposed && identical(account, activeAccounts.main);

  @override
  void initialize() {
    super.initialize();
    getUserInfo();
    queryData();
  }

  Future<void> getUserInfo() => _profile.run((attempt) async {
    final result = await MemberHttp.memberInfo(mid: mid);
    if (!attempt.current || !current) return;
    userState.value = result;
    if (!result.isSuccess) return;
    Future<void> merge(Future<LoadingState<Map<String, dynamic>>> query) async {
      final state = await query;
      if (!attempt.current || !current) return;
      if (state case Success(:final response)) {
        userStat.addAll(response.cast<String, dynamic>());
      }
    }

    await Future.wait([
      merge(MemberHttp.memberStat(mid: mid)),
      if (account.isLogin) merge(MemberHttp.memberView(mid: mid)),
    ]);
  }, replace: true);

  @override
  void applyPage(bool isRefresh, Success<SpaceArchiveData> response) {
    if (!current) return;
    _videos.merge(response.response, _direction);
    loadingState.value = Success(_videos.items);
    page++;
  }

  @override
  Future<LoadingState<SpaceArchiveData>> customGetData() =>
      MemberHttp.spaceArchive(
        type: .video,
        mid: mid,
        aid: switch (_direction) {
          .around => _aid,
          .previous => _videos.first,
          .next => _videos.last,
        },
        order: order,
        sort: _direction == ArchiveDirection.previous ? .asc : null,
        includeCursor: _direction == ArchiveDirection.around ? true : null,
      );

  Future<int> previous() async {
    if (!current || isLoading || !hasPrev) return 0;
    final size = _videos.items.length;
    _direction = .previous;
    await queryData(false);
    return _videos.items.length - size;
  }

  @override
  Future<void> onLoadMore() {
    if (!current || isLoading || !hasNext) return Future.value();
    _direction = .next;
    return queryData(false);
  }

  @override
  Future<void> onRefresh() {
    _direction = .around;
    _videos.reset();
    scrollController.jumpToTop();
    return super.onRefresh();
  }

  void queryBySort(String currentAid) {
    if (isLoading || !current) return;
    _aid = currentAid;
    order = order == .pubdate ? .click : .pubdate;
    onReload();
  }

  @override
  void release() {
    _profile.close();
    super.release();
  }
}
