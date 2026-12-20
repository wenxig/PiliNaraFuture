import 'package:material_ui/material_ui.dart';

LocalHistoryEntry sheetHistory({required VoidCallback onRemove}) =>
    LocalHistoryEntry(popGestureEnabled: true, onRemove: onRemove);
