import 'package:pilinarafuture/models_new/live/live_emote/datum.dart';

class LiveEmoteData {
  List<LiveEmoteDatum>? data;

  LiveEmoteData.fromJson(Map<String, dynamic> json)
    : data = (json['data'] as List<dynamic>?)
          ?.map((e) => LiveEmoteDatum.fromJson(e as Map<String, dynamic>))
          .toList();
}
