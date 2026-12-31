class RelationData {
  final int? attribute;
  final int? mtime;
  final List<int>? tag;
  final int? special;

  const RelationData({
    this.attribute,
    this.mtime,
    this.tag,
    this.special,
  });

  factory RelationData.fromJson(Map<String, dynamic> json) => RelationData(
    attribute: json['attribute'] as int?,
    mtime: json['mtime'] as int?,
    tag: switch (json['tag']) {
      final List<dynamic> items => List<int>.unmodifiable(items.cast<int>()),
      _ => null,
    },
    special: json['special'] as int?,
  );
}
