class Senior {
  int? status;

  Senior.fromJson(Map<String, dynamic> json) : status = json['status'] as int?;
}
