import 'dart:io';

import 'package:protoc_plugin/protoc.dart';

// Keep the formatter and analyzer out of the incremental build path.
Future<void> main() => CodeGenerator(stdin, stdout).generate();
