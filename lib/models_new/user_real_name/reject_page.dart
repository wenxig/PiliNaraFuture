class RejectPage {
  String? title;
  String? text;

  RejectPage.fromJson(Map<String, dynamic> json)
    : title = json['title'] as String?,
      text = json['text'] as String?;
}
