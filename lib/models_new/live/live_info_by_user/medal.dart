import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/live/live_medal_wall/uinfo_medal.dart';

class Medal {
  UinfoMedal? currShow;
  UinfoMedal? currWearedV2;
  UinfoMedal? lookupV2;
  bool hasMedal;

  Medal({
    this.currShow,
    this.currWearedV2,
    this.lookupV2,
    required this.hasMedal,
  });

  factory Medal.fromJson(Map<String, dynamic> json) => Medal(
    currShow: json.object('curr_show', UinfoMedal.fromJson),
    currWearedV2: json.object('curr_weared_v2', UinfoMedal.fromJson),
    lookupV2: json.object('lookup_v2', UinfoMedal.fromJson),
    hasMedal: json['up_medal'] != null,
  );
}
