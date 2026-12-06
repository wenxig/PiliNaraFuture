class UidSetting {
  int? setting;

  UidSetting.fromJson(Map<String, dynamic> json)
    : setting = json['setting'] as int?;
}
