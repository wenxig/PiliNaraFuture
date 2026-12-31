import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/member.dart';
import 'package:pilinarafuture/models_new/member/coin_like_arc/data.dart';
import 'package:pilinarafuture/models_new/member/coin_like_arc/item.dart';
import 'package:pilinarafuture/pages/common/common_list_controller.dart';

enum MemberArcType {
  coins('member.arc.coins'),
  likes('member.arc.likes');

  const MemberArcType(this._localeKey);
  final String _localeKey;
  String get title => tr(_localeKey);
}

class MemberArcController
    extends CommonListController<CoinLikeArcData, CoinLikeArcItem> {
  final dynamic mid;
  final MemberArcType type;
  MemberArcController({required this.type, required this.mid});

  @override
  void onInit() {
    super.onInit();
    queryData();
  }

  @override
  List<CoinLikeArcItem>? getDataList(CoinLikeArcData response) {
    return response.item;
  }

  @override
  Future<LoadingState<CoinLikeArcData>> customGetData() => switch (type) {
    MemberArcType.coins => MemberHttp.coinArc(mid: mid, page: page),
    MemberArcType.likes => MemberHttp.likeArc(mid: mid, page: page),
  };
}
