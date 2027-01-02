import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/member/search_archive/list.dart';
import 'package:pilinarafuture/models_new/member/search_archive/page.dart';

class SearchArchiveData {
  SearchArchiveList? list;
  Page? page;

  SearchArchiveData.fromJson(Map<String, dynamic> json)
    : list = json.object('list', SearchArchiveList.fromJson),
      page = json.object('page', Page.fromJson);
}
