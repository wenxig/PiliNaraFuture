/// Snapshot of the content above a discussion. All identifiers stay as
/// decimal strings through link serialization, including 64-bit reply IDs.
final class ReplyShare {
  const ReplyShare({
    this.video = false,
    this.part = 1,
    this.enterUri,
    this.title,
    this.cover,
    this.author,
    this.publishedAt,
    this.square = false,
  });

  final bool video;
  final int part;
  final String? enterUri;
  final String? title;
  final String? cover;
  final String? author;
  final int? publishedAt;
  final bool square;

  String link({
    required int type,
    required String oid,
    required String id,
    String? root,
  }) {
    final parent = root == null || root == '0' || root == id ? null : root;
    final primary = parent ?? id;
    if (video || (type == 1 && enterUri == null)) {
      return Uri.https('www.bilibili.com', '/video/av$oid', {
        'comment_on': '1',
        'comment_root_id': primary,
        if (parent != null) 'comment_secondary_id': id,
        if (part > 1) 'p': part.toString(),
      }).toString();
    }
    final enter =
        enterUri ??
        switch (type) {
          11 || 12 || 17 => 'bilibili://following/detail/$oid',
          _ => null,
        };
    final fields = <String, String>{
      if (parent != null) 'anchor': id,
      if (enter != null && enter.isNotEmpty) 'enterUri': enter,
    };
    return Uri(
      scheme: 'bilibili',
      host: 'comment',
      path: '/detail/$type/$oid/$primary/',
      queryParameters: fields.isEmpty ? null : fields,
    ).toString();
  }
}
