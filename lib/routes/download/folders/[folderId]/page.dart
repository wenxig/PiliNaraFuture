import 'package:pilinarafuture/pages/download/folder/view.dart';
import 'package:pilinarafuture/router/route_input.dart';

DownloadFolderPage downloadFolder(RouteInput input) =>
    DownloadFolderPage(folderId: input.params['folderId']!);
