class SpaceSsPage {
  int? total;

  SpaceSsPage.fromJson(Map<String, dynamic> json)
    : total = json["total"] as int?;
}
