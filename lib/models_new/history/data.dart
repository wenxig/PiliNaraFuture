import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/history/list.dart';
import 'package:pilinarafuture/models_new/history/tab.dart';

class HistoryData {
  List<HistoryTab>? tab;
  List<HistoryItemModel>? list;

  HistoryData.fromJson(Map<String, dynamic> json)
    : tab = json.objects('tab', HistoryTab.fromJson),
      list = json.objects('list', HistoryItemModel.fromJson);
}
