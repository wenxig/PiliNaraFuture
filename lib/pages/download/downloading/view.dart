import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart'
    hide SliverGridDelegateWithMaxCrossAxisExtent;
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/appbar/appbar.dart';
import 'package:pilinarafuture/common/widgets/flutter/pop_scope.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/view_sliver_safe_area.dart';
import 'package:pilinarafuture/design/confirm_dialog.dart';
import 'package:pilinarafuture/features/downloads/presentation/scope.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/download/bili_download_entry_info.dart';
import 'package:pilinarafuture/pages/common/multi_select/base.dart'
    show MultiSelectMixin, RemovableSelection;
import 'package:pilinarafuture/pages/download/detail/widgets/item.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/grid.dart';

class DownloadingPage extends StatefulWidget {
  const DownloadingPage({super.key});

  @override
  State<DownloadingPage> createState() => _DownloadingPageState();
}

class _DownloadingPageState extends State<DownloadingPage>
    with MultiSelectMixin<BiliDownloadEntryInfo>, GridMixin
    implements RemovableSelection<BiliDownloadEntryInfo> {
  late final _downloadService = context.downloads.queue;
  late final _waitDownloadQueue = _downloadService.waitDownloadQueue;
  @override
  ListSignal<BiliDownloadEntryInfo> get list => _waitDownloadQueue;

  @override
  Widget build(BuildContext context) {
    return SignalBuilder(
      builder: (_) {
        final enableMultiSelect = this.enableMultiSelect.value;
        return popScope(
          canPop: !enableMultiSelect,
          onPopInvokedWithResult: (didPop, result) {
            if (enableMultiSelect) {
              handleSelect();
            }
          },
          child: SimpleScaffold(
            appBar: MultiSelectAppBarWidget(
              ctr: this,
              child: AppBar(
                title: Text(
                  tr('pages.download.downloading.view.text_cdb96abb'),
                ),
                actions: [
                  IconButton(
                    tooltip: tr(
                      'pages.download.downloading.view.tooltip_461e085d',
                    ),
                    onPressed: () {
                      if (enableMultiSelect) {
                        handleSelect();
                      } else {
                        this.enableMultiSelect.value = true;
                      }
                    },
                    icon: const Icon(Icons.edit_note),
                  ),
                  const SizedBox(width: 6),
                ],
              ),
            ),
            body: CustomScrollView(
              slivers: [
                ViewSliverSafeArea(
                  sliver: SignalBuilder(
                    builder: (_) {
                      if (_waitDownloadQueue.isNotEmpty) {
                        return SliverGrid.builder(
                          gridDelegate: gridDelegate,
                          itemCount: _waitDownloadQueue.length,
                          itemBuilder: (context, index) {
                            final entry = _waitDownloadQueue[index];
                            final isCurr = entry.cid == _downloadService.curCid;
                            return DetailItem(
                              entry: entry,
                              downloadService: _downloadService,
                              showTitle: true,
                              isCurr: isCurr,
                              customOnLongPress: () {
                                this.enableMultiSelect.value = true;
                                onSelect(entry);
                              },
                              onDelete: () => _downloadService.deleteDownload(
                                entry: entry,
                                removeQueue: true,
                                downloadNext:
                                    isCurr &&
                                    entry.status == DownloadStatus.downloading,
                              ),
                              controller: this,
                            );
                          },
                        );
                      }
                      return const HttpError();
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  void onRemove() {
    showConfirmDialog(
      context: context,
      title: Text(tr('pages.download.downloading.view.text_410071c0')),
      onConfirm: () async {
        SmartDialog.showLoading();
        final allChecked = this.allChecked.toSet();
        final isDownloading =
            _downloadService.curDownload.value?.status ==
            DownloadStatus.downloading;
        for (final entry in allChecked) {
          await _downloadService.deleteDownload(
            entry: entry,
            refresh: false,
            downloadNext: false,
          );
        }
        _downloadService.waitDownloadQueue.removeWhere(allChecked.contains);
        _downloadService.changes.publish();
        if (isDownloading && _downloadService.curDownload.value == null) {
          _downloadService.nextDownload();
        }
        if (enableMultiSelect.value) {
          handleSelect();
        }
        SmartDialog.dismiss();
      },
    );
  }
}
