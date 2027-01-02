class InteractStatus {
  bool canModify;
  int status;

  InteractStatus.fromJson(Map<String, dynamic> json)
    : canModify = json["can_modify"] as bool,
      status = json["status"] as int;
}
