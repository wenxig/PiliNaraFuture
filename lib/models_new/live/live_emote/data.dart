import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/live/live_emote/datum.dart';

class LiveEmoteData {
  List<LiveEmoteDatum>? data;

  LiveEmoteData.fromJson(Map<String, dynamic> json)
    : data = json.objects('data', LiveEmoteDatum.fromJson);
}
