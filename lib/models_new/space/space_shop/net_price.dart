class NetPrice {
  String? netPrice;
  String? priceSymbol;
  String? pricePrefix;

  NetPrice.fromJson(Map<String, dynamic> json)
    : netPrice = json['netPrice'] as String?,
      priceSymbol = json['priceSymbol'] as String?,
      pricePrefix = json['pricePrefix'] as String?;
}
