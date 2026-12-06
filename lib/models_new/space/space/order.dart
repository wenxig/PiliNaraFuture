class Order {
  String? title;
  String? value;

  Order.fromJson(Map<String, dynamic> json)
    : title = json['title'] as String?,
      value = json['value'] as String?;
}
