import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/live.dart';
import 'package:pilinarafuture/models_new/live/live_emote/datum.dart';
import 'package:pilinarafuture/presentation/page_model.dart';

typedef EmotePacks = List<LiveEmoteDatum>?;

final class LiveEmotePanelController
    extends DetailPageModel<EmotePacks, EmotePacks> {
  LiveEmotePanelController(
    this.roomId, {
    this._load = LiveHttp.getLiveEmoticons,
  });
  final int roomId;
  final Future<LoadingState<EmotePacks>> Function({required int roomId}) _load;

  @override
  void initialize() {
    super.initialize();
    queryData();
  }

  @override
  Future<LoadingState<EmotePacks>> customGetData() => _load(roomId: roomId);
}
