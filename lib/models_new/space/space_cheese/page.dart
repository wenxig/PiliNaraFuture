class SpaceCheesePage {
  bool? next;

  SpaceCheesePage.fromJson(Map<String, dynamic> json)
    : next = json['next'] as bool?;
}
