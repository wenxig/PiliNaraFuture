class HostList {
  String? host;
  int? port;
  int? wssPort;
  int? wsPort;

  HostList.fromJson(Map<String, dynamic> json)
    : host = json['host'] as String?,
      port = json['port'] as int?,
      wssPort = json['wss_port'] as int?,
      wsPort = json['ws_port'] as int?;
}
