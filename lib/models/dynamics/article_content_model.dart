import 'package:flutter/foundation.dart' show kDebugMode, Brightness;

import 'package:pilinarafuture/domain/image_geometry.dart';
import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models/dynamics/emoji.dart';
import 'package:pilinarafuture/models/dynamics/eva3_comment.dart';
import 'package:pilinarafuture/models/dynamics/eva3_opus.dart';
import 'package:pilinarafuture/models/dynamics/eva3_toy.dart';
import 'package:pilinarafuture/models/dynamics/eva3_user.dart';
import 'package:pilinarafuture/models/dynamics/eva3_video.dart';
import 'package:pilinarafuture/models/dynamics/eva3_vote.dart';
import 'package:pilinarafuture/models/dynamics/vote_model.dart';
import 'package:pilinarafuture/utils/color_utils.dart';
import 'package:pilinarafuture/utils/parse_int.dart';

class ArticleContentModel {
  int? align;
  int? paraType;
  Text? text;
  Format? format;
  Line? line;
  Pic? pic;
  LinkCard? linkCard;
  Code? code;
  L1st? list;
  Text? heading;
  Blockquote? blockquote;

  ArticleContentModel.fromJson(Map<String, dynamic> json) {
    align = json['align'] as int?;
    paraType = json['para_type'] as int?;
    text = json.object('text', Text.fromJson);
    format = json.object('format', Format.fromJson);
    line = json.object('line', Line.fromJson);
    pic = json.object('pic', Pic.fromJson);
    linkCard = json.object('link_card', LinkCard.fromJson);
    code = json.object('code', Code.fromJson);
    list = json.object('list', L1st.fromJson);
    heading = json.object('heading', Text.fromJson);
    blockquote = json.object('blockquote', Blockquote.fromJson);
  }
}

class Blockquote {
  List<ArticleContentModel>? children;

  Blockquote.fromJson(Map<String, dynamic> json) {
    children = json.objects('children', ArticleContentModel.fromJson);
  }
}

class Pic {
  List<Pic>? pics;
  int? style;
  String? url;
  double? width;
  double? height;
  num? size;
  String? liveUrl;
  bool? isLongPic;

  Pic.fromJson(Map<String, dynamic> json) {
    url = json['url'] as String?;
    width = parseDimension(json['width']);
    height = parseDimension(json['height']);
    size = parseDimension(json['size']);
    pics = json.objects('pics', Pic.fromJson);
    style = json['style'] as int?;
    liveUrl = json['live_url'] as String?;
    if (width != null && height != null) {
      isLongPic = (height! / width!) > longImageRatio;
    }
  }
}

class Line {
  Line({
    this.pic,
  });
  Pic? pic;

  Line.fromJson(Map<String, dynamic> json) {
    pic = json.object('pic', Pic.fromJson);
  }
}

class Format {
  Format({
    this.align,
  });
  int? align;

  Format.fromJson(Map<String, dynamic> json) {
    align = json['align'] as int?;
  }
}

class Text {
  Text({
    this.nodes,
  });
  List<Node>? nodes;

  Text.fromJson(Map<String, dynamic> json) {
    nodes = json.objects('nodes', Node.fromJson);
  }
}

class Node {
  int? nodeType;
  Word? word;
  Link? link;
  Rich? rich;
  Formula? formula;
  String? type;

  Node.fromJson(Map<String, dynamic> json) {
    nodeType = json['node_type'] as int?;
    word = json.object('word', Word.fromJson);
    link = json.object('link', Link.fromJson);
    rich = json.object('rich', Rich.fromJson);
    formula = json.object('formula', Formula.fromJson);
    type = json['type'] as String?;
  }
}

class Formula {
  String? latexContent;

  Formula.fromJson(Map<String, dynamic> json) {
    latexContent = json['latex_content'] as String?;
  }
}

class Link {
  String? showText;
  String? link;
  Style? style;

  Link.fromJson(Map<String, dynamic> json) {
    showText = json['show_text'] as String?;
    link = json['link'] as String?;
    style = json.object('style', Style.fromJson);
  }

  double get effectiveFontSize => _fontLevel2Size(style?.fontLevel);
}

int? _parseColor(dynamic rawColor) {
  if (rawColor is! String) return null;
  try {
    if (rawColor.startsWith('#')) {
      return ColourUtils.parse2Int(rawColor);
    } else if (rawColor.startsWith('var')) {
      // "var(--Re6, #E23D3D)"
      return ColourUtils.parse2Int(
        rawColor.substring(rawColor.length - 8, rawColor.length - 1),
      );
    }
  } catch (_) {
    if (kDebugMode) throw rawColor;
  }
  return null;
}

class Word {
  String? words;
  double? fontSize;
  Style? style;
  int? color;
  int? darkColor;
  int? adaptiveColor(Brightness brightness) =>
      brightness == .dark ? darkColor ?? color : color;
  String? fontLevel;

  Word.fromJson(Map<String, dynamic> json) {
    words = json['words'] as String?;
    if (json['font_size'] case final num rawSize when rawSize != 0) {
      fontSize = rawSize.toDouble();
    }
    style = json.object('style', Style.fromJson);
    color = _parseColor(json['color']);
    darkColor = _parseColor(json['dark_color']);
    fontLevel = json['font_level'] as String?;
  }

  // font_level 映射处理：
  //   "small"   → 13px
  //   "regular" → 16px（与旧版 HTML 专栏基准一致）
  //   其余/null → 同 regular
  double get effectiveFontSize =>
      fontSize ?? _fontLevel2Size(style?.fontLevel ?? fontLevel);
}

double _fontLevel2Size(String? fontLevel) => switch (fontLevel) {
  'small' => 13.0,
  'xxLarge' => 24.0,
  _ => 16.0, // 'regular'
};

class Style {
  Style({
    this.bold,
    this.italic,
    this.strikethrough,
  });
  bool? bold;
  bool? italic;
  bool? strikethrough;
  String? fontLevel;

  double get fontSize => _fontLevel2Size(fontLevel);

  Style.fromJson(Map<String, dynamic> json) {
    bold = json['bold'] as bool?;
    italic = json['italic'] as bool?;
    strikethrough = json['strikethrough'] as bool?;
    fontLevel = json['font_level'] as String?;
  }
}

class Rich {
  Style? style;
  String? jumpUrl;
  String? origText;
  String? text;
  String? type;
  String? rid;
  Emoji? emoji;

  Rich.fromJson(Map<String, dynamic> json) {
    style = json.object('style', Style.fromJson);
    jumpUrl = json['jump_url'] as String?;
    origText = json['orig_text'] as String?;
    text = json['text'] as String?;
    type = json['type'] as String?;
    rid = json['rid'] as String?;
    emoji = json.object('emoji', Emoji.fromJson);
  }
}

class Ugc {
  String? cover;
  String? descSecond;
  String? duration;
  String? headText;
  String? idStr;
  String? jumpUrl;
  bool? multiLine;
  String? title;

  Ugc.fromJson(Map<String, dynamic> json) {
    cover = json['cover'] as String?;
    descSecond = json['desc_second'] as String?;
    duration = json['duration'] as String?;
    headText = json['head_text'] as String?;
    idStr = json['id_str'] as String?;
    jumpUrl = json['jump_url'] as String?;
    multiLine = json['multi_line'] as bool?;
    title = json['title'] as String?;
  }
}

class Card {
  String? oid;
  String? type;
  Ugc? ugc;
  ItemNull? itemNull;
  Common? common;
  Live? live;
  Opus? opus;
  SimpleVoteInfo? vote;
  Music? music;
  Goods? goods;
  Eva3Video? eva3Video;
  Eva3Opus? eva3Opus;
  Eva3User? eva3User;
  Eva3Toy? eva3Toy;
  Eva3Vote? eva3Vote;
  Eva3Comment? eva3Comment;
  // archive, match, reserve, upower_lottery

  Card.fromJson(Map<String, dynamic> json) {
    oid = json['oid'] as String?;
    type = json['type'] as String?;
    ugc = json.object('ugc', Ugc.fromJson);
    itemNull = json.object('item_null', ItemNull.fromJson);
    common = json.object('common', Common.fromJson);
    live = json.object('live', Live.fromJson);
    opus = json.object('opus', Opus.fromJson);
    vote = json.object('vote', SimpleVoteInfo.fromJson);
    music = json.object('music', Music.fromJson);
    goods = json.object('goods', Goods.fromJson);
    eva3Video = json.object('eva3_video', Eva3Video.fromJson);
    eva3Opus = json.object('eva3_opus', Eva3Opus.fromJson);
    eva3User = json.object('eva3_user', Eva3User.fromJson);
    eva3Toy = json.object('eva3_toy', Eva3Toy.fromJson);
    eva3Vote = json.object('eva3_vote', Eva3Vote.fromJson);
    eva3Comment = json.object('eva3_comment', Eva3Comment.fromJson);
  }
}

class Goods {
  String? headIcon;
  String? headText;
  String? jumpUrl;
  List<GoodsItem>? items;

  Goods.fromJson(Map<String, dynamic> json) {
    headIcon = json['head_icon'] as String?;
    headText = json['head_text'] as String?;
    jumpUrl = json['jump_url'] as String?;
    items = json.objects('items', GoodsItem.fromJson);
  }
}

class GoodsItem {
  String? brief;
  String? cover;
  dynamic id;
  String? jumpDesc;
  String? jumpUrl;
  String? name;
  String? price;

  GoodsItem.fromJson(Map<String, dynamic> json) {
    brief = json['brief'] as String?;
    cover = json['cover'] as String?;
    id = json['id'];
    jumpDesc = json['jump_desc'] as String?;
    jumpUrl = json['jump_url'] as String?;
    name = json['name'] as String?;
    price = json['price'] as String?;
  }
}

class Music {
  String? cover;
  int? id;
  String? jumpUrl;
  String? label;
  String? title;

  Music.fromJson(Map<String, dynamic> json) {
    cover = json['cover'] as String?;
    id = safeToInt(json['id']);
    jumpUrl = json['jump_url'] as String?;
    label = json['label'] as String?;
    title = json['title'] as String?;
  }
}

class Opus {
  int? authorMid;
  String? authorName;
  String? cover;
  String? jumpUrl;
  String? title;
  int? statView;

  Opus.fromJson(Map<String, dynamic> json) {
    authorMid = safeToInt(json['author']?['mid']);
    authorName = json['author']?['name'] as String?;
    cover = json['cover'] as String?;
    jumpUrl = json['jump_url'] as String?;
    title = json['title'] as String?;
    statView = safeToInt(json['stat']?['view']);
  }
}

class Live {
  String? cover;
  String? descFirst;
  String? descSecond;
  String? title;
  String? jumpUrl;
  int? id;
  int? liveState;
  int? reserveType;
  String? badgeText;

  Live.fromJson(Map<String, dynamic> json) {
    cover = json['cover'] as String?;
    descFirst = json['desc_first'] as String?;
    descSecond = json['desc_second'] as String?;
    title = json['title'] as String?;
    jumpUrl = json['jump_url'] as String?;
    id = safeToInt(json['id']);
    liveState = safeToInt(json['live_state']);
    reserveType = safeToInt(json['reserve_type']);
    badgeText = json['badge']?['text'] as String?;
  }
}

class Common {
  Common({
    this.cover,
    this.desc,
    this.desc1,
    this.desc2,
    this.headText,
    this.idStr,
    this.jumpUrl,
    this.style,
    this.subType,
    this.title,
  });
  String? cover;
  String? desc;
  String? desc1;
  String? desc2;
  String? headText;
  String? idStr;
  String? jumpUrl;
  int? style;
  String? subType;
  String? title;
  String? titlePrefix;

  Common.fromJson(Map<String, dynamic> json) {
    cover = json['cover'] as String?;
    desc = json['desc'] as String?;
    desc1 = json['desc1'] as String?;
    desc2 = json['desc2'] as String?;
    headText = json['head_text'] as String?;
    idStr = json['id_str'] as String?;
    jumpUrl = json['jump_url'] as String?;
    style = json['style'] as int?;
    subType = json['sub_type'] as String?;
    title = json['title'] as String?;
    titlePrefix = json['title_prefix'] as String?;
  }
}

class ItemNull {
  ItemNull({
    this.icon,
    this.text,
  });
  String? icon;
  String? text;

  ItemNull.fromJson(Map<String, dynamic> json) {
    icon = json['icon'] as String?;
    text = json['text'] as String?;
  }
}

class LinkCard {
  LinkCard({
    this.card,
  });
  Card? card;

  LinkCard.fromJson(Map<String, dynamic> json) {
    card = json.object('card', Card.fromJson);
  }
}

class L1st {
  List<Item>? items;
  List<Child>? children;
  int? style;

  L1st.fromJson(Map<String, dynamic> json) {
    items = json.objects('items', Item.fromJson);
    children = json.objects('children', Child.fromJson);
    style = json['style'] as int?;
  }
}

class Child {
  List<ArticleContentModel>? children;

  Child.fromJson(Map<String, dynamic> json) {
    children = json.objects('children', ArticleContentModel.fromJson);
  }
}

class Item {
  int? level;
  int? order;
  List<Node>? nodes;

  Item.fromJson(Map<String, dynamic> json) {
    level = json['level'] as int?;
    order = json['order'] as int?;
    nodes = json.objects('nodes', Node.fromJson);
  }
}

class Code {
  String? content;
  String? lang;

  Code.fromJson(Map<String, dynamic> json) {
    content = json['content'] as String?;
    lang = json['lang'] as String?;
  }
}
