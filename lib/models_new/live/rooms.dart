import 'package:pilinarafuture/models_new/live/live_feed_index/card_data_list_item.dart';

/// Both feed variants expose room rows. Navigation and following cards stay
/// in the home response and never enter the paginated room list.
abstract interface class LiveRoomPage {
  List<CardLiveItem>? get cardList;
}
