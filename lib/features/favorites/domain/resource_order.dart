import 'package:pilinarafuture/domain/order_draft.dart';
import 'package:pilinarafuture/models_new/fav/fav_detail/media.dart';

Object resourceKey(FavDetailItemModel item) =>
    item.id == null || item.type == null ? item : (item.id, item.type);

/// The wire format records each move after its predecessor, including the
/// sentinel for the start. Keep the sequence for a second move of the same row.
String resourceOrder(OrderDraft<FavDetailItemModel> draft) {
  String address(FavDetailItemModel? item) =>
      item == null ? '0:0' : '${item.id}:${item.type}';
  return draft.moves
      .map((move) => '${address(move.after)}:${address(move.item)}')
      .join(',');
}
