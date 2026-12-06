class MedalInfo {
  int? wearingStatus;

  MedalInfo.fromJson(Map<String, dynamic> json)
    : wearingStatus = json['wearing_status'] as int?;
}
