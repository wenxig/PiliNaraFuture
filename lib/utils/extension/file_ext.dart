import 'dart:io' show FileSystemEntity;

extension FileSystemEntityExt on FileSystemEntity {
  Future<void> tryDel({bool recursive = false}) =>
      delete(recursive: recursive).catchError((_) => this);
}
