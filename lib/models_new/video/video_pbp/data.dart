class PbpData {
  int? stepSec;
  Events? events;

  PbpData.fromJson(Map<String, dynamic> json)
    : stepSec = json["step_sec"],
      events = json["events"] == null ? null : Events.fromJson(json["events"]);
}

class Events {
  List<double>? eDefault;

  Events.fromJson(Map<String, dynamic> json)
    : eDefault = (json["default"] as List?)
          ?.map((e) => (e as num).toDouble())
          .toList();
}
