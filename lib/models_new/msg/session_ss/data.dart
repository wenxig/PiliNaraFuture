class SessionSsData {
  int? followStatus;
  int? pushSetting;
  int? showPushSetting;

  SessionSsData.fromJson(Map<String, dynamic> json)
    : followStatus = json['follow_status'] as int?,
      pushSetting = json['push_setting'] as int?,
      showPushSetting = json['show_push_setting'] as int?;
}
