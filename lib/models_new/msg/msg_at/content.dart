class MsgAtContent {
  String? business;
  String? image;
  String? sourceContent;
  String? nativeUri;

  MsgAtContent.fromJson(Map<String, dynamic> json)
    : business = json['business'] as String?,
      image = json['image'] as String?,
      sourceContent = json['source_content'] as String?,
      nativeUri = json['native_uri'] as String?;
}
