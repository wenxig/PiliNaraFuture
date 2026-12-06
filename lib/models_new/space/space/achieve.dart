class Achieve {
  bool? isDefault;
  String? image;
  String? achieveUrl;

  Achieve.fromJson(Map<String, dynamic> json)
    : isDefault = json['is_default'] as bool?,
      image = json['image'] as String?,
      achieveUrl = json['achieve_url'] as String?;
}
