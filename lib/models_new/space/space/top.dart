typedef CollectionCursor = ({int id, int type});

class CollectionPage {
  final List<TopImage> items;
  final int total;
  final CollectionCursor? next;
  final bool isPublic;

  CollectionPage.fromJson(Map<String, dynamic> json)
    : items = TopImage.parseList(json['result']),
      total = _integer(json['total']),
      isPublic = json['collection_public'] != false,
      next = switch (json['page']) {
        {'has_more': true, 'last_id': final id, 'last_type': final type}
            when _integer(id) > 0 =>
          (id: _integer(id), type: _integer(type)),
        _ => null,
      };
}

int _integer(Object? value) => int.tryParse('$value') ?? 0;
String _text(Object? value) => value is String ? value.trim() : '';

String? _detail(Object? value) {
  final uri = Uri.tryParse(_text(value));
  if (uri == null ||
      !['http', 'https'].contains(uri.scheme) ||
      uri.userInfo.isNotEmpty ||
      uri.hasPort ||
      !(uri.host == 'bilibili.com' || uri.host.endsWith('.bilibili.com'))) {
    return null;
  }
  return uri.replace(scheme: 'https').toString();
}

// 精选头图和全部收藏共用标题、封面和跳转信息。只有精选区播放动态资源。
class TopImage {
  final String fullCover;
  final String header;
  final double dy;
  final String title;
  final String number;
  final String icon;
  final int? color;
  final String? detailUrl;
  final int owned;
  final int total;
  final String? video;
  final bool hasSound;

  const TopImage._({
    required this.fullCover,
    required this.header,
    required this.dy,
    required this.title,
    required this.number,
    required this.icon,
    required this.color,
    required this.detailUrl,
    required this.owned,
    required this.total,
    required this.video,
    required this.hasSound,
  });

  static List<TopImage> parseList(Object? entries) => [
    if (entries is List)
      for (final entry in entries.whereType<Map<String, dynamic>>())
        ?_parse(entry),
  ];

  static TopImage? _parse(Map<String, dynamic> json) {
    final extra = json['extra'];
    if (extra is Map && extra['hidden'] == true) return null;
    final item = json['item'];
    final image = item is Map ? item['image'] : null;
    final animation = item is Map ? item['animation'] : null;
    final cover = [
      _text(json['cover']),
      if (item is Map) _text(item['cover']),
      if (image is Map) _text(image['default_image']),
      if (animation is Map) _text(animation['animation_first_frame']),
    ].where((url) => url.isNotEmpty).firstOrNull;
    if (cover == null) return null;
    final header = image is Map ? _text(image['default_image']) : '';
    final title = json['title'];
    final color = title is Map ? _text(title['title_color']) : '';
    final urls = animation is Map ? animation['animation_video_urls'] : null;
    return TopImage._(
      fullCover: cover,
      header: header.isEmpty ? cover : header,
      dy: _alignment(image ?? animation),
      title: title is Map ? _text(title['title']) : '',
      number: title is Map ? _text(title['sub_title']) : '',
      icon: title is Map ? _text(title['title_icon']) : '',
      color: color.length == 7 && color.startsWith('#')
          ? int.tryParse('ff${color.substring(1)}', radix: 16)
          : null,
      detailUrl: extra is Map ? _detail(extra['detail_jump_url']) : null,
      owned: extra is Map ? _integer(extra['owned']) : 0,
      total: extra is Map ? _integer(extra['total']) : 0,
      video: urls is List
          ? urls
                .whereType<String>()
                .where((s) => s.startsWith('https://'))
                .firstOrNull
          : null,
      hasSound: animation is Map && animation['is_silence'] == false,
    );
  }

  static double _alignment(Object? image) {
    if (image is! Map) return 0;
    final height = _integer(image['height']);
    final coords = _text(image['location']).split('-');
    if (height <= 0 || coords.length < 3) return 0;
    final start = int.tryParse(coords[1]);
    final end = int.tryParse(coords[2]);
    if (start == null || end == null || end <= start) return 0;
    return ((start + end) / height - 1).clamp(-1.0, 1.0);
  }
}
