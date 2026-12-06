class UpAction {
  bool? like;
  bool? reply;

  UpAction.fromJson(Map<String, dynamic> json)
    : like = json['like'] as bool?,
      reply = json['reply'] as bool?;
}
