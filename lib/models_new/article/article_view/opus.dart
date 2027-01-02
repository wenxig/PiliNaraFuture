import 'package:pilinarafuture/models/dynamics/article_content_model.dart';

class ArticleOpus {
  List<ArticleContentModel>? content;

  ArticleOpus.fromJson(Map<String, dynamic> json) {
    if (json['content']?['paragraphs'] case List<dynamic> list) {
      content = list
          .map((i) => ArticleContentModel.fromJson(i as Map<String, dynamic>))
          .toList();
    }
  }
}
