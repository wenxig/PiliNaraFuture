import 'package:sqlite3/sqlite3.dart';

Future<void> initializeArchiveDatabase() async {}

Database openArchiveDatabase(String path, {bool readOnly = false}) => sqlite3
    .open(path, mode: readOnly ? OpenMode.readOnly : OpenMode.readWriteCreate);
