class ArgueInfo {
  String? argueMsg;

  ArgueInfo.fromJson(Map<String, dynamic> json)
    : argueMsg = json['argue_msg'] as String?;
}
