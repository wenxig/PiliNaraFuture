import 'package:pilinarafuture/domain/json_fields.dart';

class PbpData {
  int? stepSec;
  Events? events;

  PbpData.fromJson(Map<String, dynamic> json)
    : stepSec = json["step_sec"] as int?,
      events = json.object('events', Events.fromJson);
}

class Events {
  List<double>? eDefault;

  Events.fromJson(Map<String, dynamic> json)
    : eDefault = (json["default"] as List?)
          ?.map((e) => (e as num).toDouble())
          .toList();
}
