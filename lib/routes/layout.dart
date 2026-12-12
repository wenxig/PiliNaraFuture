import 'package:flutter/widgets.dart';

/// The first page hosts the persistent main tabs. Detail pages share this
/// navigator so native gestures, dialogs and the PiP observer see one stack.
Navigator rootLayout({
  required GlobalKey<NavigatorState> key,
  required List<Page<dynamic>> pages,
  required DidRemovePageCallback onRemove,
  required List<NavigatorObserver> observers,
}) => Navigator(
  key: key,
  pages: List.unmodifiable(pages),
  onDidRemovePage: onRemove,
  observers: observers,
);
