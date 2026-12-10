import 'dart:async';
import 'dart:js_interop';

import 'package:sqlite3/wasm.dart';

@JS('navigator.locks.request')
external JSPromise<JSAny?> _requestLock(JSString name, JSFunction callback);

late WasmSqlite3 _sqlite;

Future<void> initializeArchiveDatabase() async {
  // IndexedDbFileSystem caches pages in memory. Only one tab may open
  // the archive at a time; closing the tab releases its Web Lock.
  final initialized = Completer<void>();
  unawaited(
    _requestLock(
      'pilinarafuture-danmaku'.toJS,
      ((JSObject lock) {
        return (() async {
          _sqlite = await WasmSqlite3.loadFromUrlString('sqlite3.wasm');
          final fs = await IndexedDbFileSystem.open(
            dbName: 'pilinarafuture-danmaku',
          );
          _sqlite.registerVirtualFileSystem(fs, makeDefault: true);
          initialized.complete();
          await Completer<void>().future;
        })().toJS;
      }).toJS,
    ).toDart.then<void>(
      (_) {},
      onError: (Object error, StackTrace stack) {
        if (!initialized.isCompleted) initialized.completeError(error, stack);
      },
    ),
  );
  await initialized.future;
}

CommonDatabase openArchiveDatabase(String path, {bool readOnly = false}) =>
    _sqlite.open(
      path,
      mode: readOnly ? OpenMode.readOnly : OpenMode.readWriteCreate,
    );
