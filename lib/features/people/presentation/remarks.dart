import 'package:pilinarafuture/features/people/data/directory.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';

final _remarkVersion = signal(0);
void refreshRemarks() => _remarkVersion.value++;

bool get replaceNames {
  _remarkVersion.value;
  return Pref.remarkReplaceName;
}

/// Inline labels preserve line breaks. Names only use the first line.
String? remarkOf(int? mid) {
  _remarkVersion.value;
  if (mid == null) return null;
  final remark = people.remarks[mid];
  return (remark == null || remark.isEmpty) ? null : remark;
}

String remarkedName(int? mid, String rawName) {
  if (!replaceNames) return rawName;
  final remark = remarkOf(mid);
  if (remark == null) return rawName;
  final firstLine = remark.split('\n').first.trim();
  return firstLine.isEmpty ? rawName : firstLine;
}
