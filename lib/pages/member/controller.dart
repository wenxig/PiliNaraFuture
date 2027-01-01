import 'package:flutter/widgets.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/people/application/relationships.dart';
import 'package:pilinarafuture/features/people/application/reminder.dart';
import 'package:pilinarafuture/features/people/data/relationships.dart';
import 'package:pilinarafuture/features/people/presentation/space_navigation.dart';
import 'package:pilinarafuture/http/member.dart';
import 'package:pilinarafuture/http/user.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/model_owner.dart';
import 'package:pilinarafuture/models_new/space/space/data.dart';
import 'package:pilinarafuture/models_new/space/space/elec.dart';
import 'package:pilinarafuture/models_new/space/space/live.dart';
import 'package:pilinarafuture/models_new/space/space/reservation_card_list.dart';
import 'package:pilinarafuture/models_new/space/space/setting.dart';
import 'package:pilinarafuture/models_new/space/space/tab2.dart';
import 'package:pilinarafuture/presentation/page_model.dart';
import 'package:pilinarafuture/settings/navigation.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/state/signals.dart';

class MemberController extends DetailPageModel<SpaceData, SpaceData?> {
  MemberController({
    required this.mid,
    required TickerProvider vsync,
    this.fromViewAid,
    this._load = MemberHttp.space,
    this._claim = UserHttp.vipExpAdd,
    Relationships? relationships,
  }) : navigation = SpaceNavigation(vsync),
       relationships = relationships ?? activeRelationships;

  final Relationships relationships;
  final Future<LoadingState<SpaceData>> Function({
    required int mid,
    String? fromViewAid,
  })
  _load;
  final Future<LoadingState<void>> Function() _claim;
  final SpaceNavigation navigation;
  final int mid;
  String? username;
  String? userAvatar;

  final account = activeAccounts.main;
  bool get current =>
      !disposed &&
      identical(account, activeAccounts.main) &&
      relationships.current;
  int _readAt = 0;
  int _revision = 0;
  bool _claiming = false;
  static const _cancelled = Failure(null, kind: FailureKind.cancelled);
  Live? live;
  int? silence;

  int? isFollowed; // 被关注
  final relation = signal(0);
  bool get isFollow {
    final relation = this.relation.value;
    return relation != 0 && relation != 128 && relation != -1;
  }

  SpaceSetting? spaceSetting;
  List<ElecItem>? charges;
  int? chargeCount;
  bool get hasCharge => chargeCount != null && chargeCount! > 0;

  int? medal;
  List<Owner>? guards;
  Object? guardCount;
  bool get hasGuard => guards?.isNotEmpty ?? false;

  List<SpaceReminder> reminders = const [];

  final String? fromViewAid;

  @override
  void initialize() {
    super.initialize();
    queryData();
  }

  @override
  bool customHandleResponse(bool isRefresh, Success<SpaceData> response) {
    final data = response.response;
    final card = data.card;
    username = card?.name ?? '';
    userAvatar = card?.face;

    // charge
    final elec = data.elec;
    charges = elec?.list;
    chargeCount = elec?.total;
    // guard
    final guard = data.guard;
    guards = guard?.item;
    guardCount = guard?.count;
    // medal
    medal = data.medal;

    late final List<SpaceReminder> snapshot;
    bool active() => current && identical(reminders, snapshot);
    snapshot = [
      for (final item
          in data.reservationCardList ?? const <ReservationCardItem>[])
        SpaceReminder(item, current: active, update: UserHttp.spaceReserve),
    ];
    reminders = snapshot;

    if (_readAt == _revision) {
      isFollowed = card?.relation?.isFollowed;
      relation.value = switch (data.relation) {
        -1 => 128,
        -999 => data.guestRelation == -1 ? -1 : 0,
        _ when card?.relation?.isFollow == 1 =>
          data.relSpecial == 1 ? -10 : card?.relation?.status ?? 2,
        _ => data.relation ?? 0,
      };
    }
    live = data.live;
    silence = card?.silence;
    final collections =
        (data.ugcSeason?.count ?? 0) > 0 ||
        data.series?.item?.isNotEmpty == true;
    navigation.setSections(
      data.tab2 ?? const [],
      hasHome: data.hasItem == true,
      showShop: prefs.read(K.showMemberShop),
      defaultTab: data.defaultTab,
      preference: prefs.memberTab,
      collectionsTitle: collections
          ? tr('pages.member_contribute.controller.title_23a3244e')
          : null,
    );
    if (mid == account.mid) {
      spaceSetting = data.setting;
    }
    loadingState.value = response;
    return true;
  }

  @override
  bool handleError(String? errMsg) {
    navigation.setSections([
      SpaceTab2(
        title: tr('pages.member.controller.title_780353e5'),
        param: 'dynamic',
      ),
      SpaceTab2(
        title: tr('pages.member.controller.title_d627c377'),
        param: 'contribute',
        items: [
          SpaceTab2Item(
            title: tr('pages.member.controller.title_c20f7618'),
            param: 'video',
          ),
        ],
      ),
      SpaceTab2(
        title: tr('pages.member.controller.title_60a53514'),
        param: 'favorite',
      ),
      SpaceTab2(
        title: tr('pages.member.controller.title_0cf49169'),
        param: 'bangumi',
      ),
    ]);
    username = errMsg;
    loadingState.value = const Success(null);
    return true;
  }

  @override
  Future<LoadingState<SpaceData>> customGetData() async {
    if (!current) return _cancelled;
    _readAt = _revision;
    final response = await _load(mid: mid, fromViewAid: fromViewAid);
    return current ? response : _cancelled;
  }

  void acceptRelation(int status) {
    if (!current) return;
    ++_revision;
    relation.value = status;
  }

  Future<LoadingState<void>> setBlocked(bool block) async {
    if (!current || (relation.peek() == 128) == block) return _cancelled;
    final result = await relationships.change(mid, block ? .block : .unblock);
    if (!current) return _cancelled;
    if (result.isSuccess) acceptRelation(block ? 128 : 0);
    return result;
  }

  Future<LoadingState<void>> removeFan() async {
    if (!current || isFollowed != 1) return _cancelled;
    final result = await relationships.change(mid, .removeFan);
    if (!current) return _cancelled;
    if (result.isSuccess) {
      isFollowed = null;
      acceptRelation(relation.peek() == 4 ? 2 : relation.peek());
    }
    return result;
  }

  Future<LoadingState<void>> claimExperience() async {
    if (!current || _claiming) return _cancelled;
    _claiming = true;
    try {
      final result = await _claim();
      return current ? result : _cancelled;
    } finally {
      _claiming = false;
    }
  }

  @override
  void release() {
    navigation.dispose();
    super.release();
  }
}
