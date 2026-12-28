import 'package:pilinarafuture/common/widgets/list_morph.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/i18n/strings.dart';

import 'dart:async' show Timer;
import 'dart:convert' show jsonDecode;

import 'package:pilinarafuture/common/constants.dart';
import 'package:pilinarafuture/common/widgets/button/icon_button.dart';
import 'package:pilinarafuture/common/widgets/flutter/popup_menu.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/loading_widget.dart';
import 'package:pilinarafuture/common/widgets/selection_text.dart';
import 'package:pilinarafuture/services/logger.dart';
import 'package:pilinarafuture/utils/date_utils.dart';
import 'package:pilinarafuture/utils/page_utils.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';
import 'package:pilinarafuture/utils/utils.dart';
import 'package:pilinarafuture/services/error_reporting.dart';
import 'package:catcher_2/utils/log_printer.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

const _snackBarDisplayDuration = Duration(seconds: 1);

class LogsPage extends StatefulWidget {
  const LogsPage({super.key});

  @override
  State<LogsPage> createState() => _LogsPageState();
}

class _LogsPageState extends State<LogsPage> {
  List<_ExpandedItem<Report>> logsContent = [];
  _ExpandedItem<_DeviceInfo>? _deviceInfo;
  late bool enableLog = Pref.enableLog;

  @override
  void initState() {
    _initDeviceInfo();
    getLog();
    super.initState();
  }

  void _initDeviceInfo() {
    if (Catcher2.instance case final c?) {
      _deviceInfo = _ExpandedItem((
        c.deviceParameters,
        c.applicationParameters,
        c.customParameters,
      ));
    }
  }

  Future<void> getLog() async {
    final logsPath = await LoggerUtils.getLogsPath();
    logsContent = (await logsPath.readAsLines()).reversed.map((i) {
      try {
        final log = Report.fromJson(jsonDecode(i));
        return _ExpandedItem(log);
      } catch (e, s) {
        return _ExpandedItem(
          Report(
            'Parse log failed: $e\n\n\n$i',
            s,
            DateTime.now(),
            const {},
            const {},
            const {},
            null,
          ),
        );
      }
    }).toList();
    if (mounted) {
      setState(() {});
    }
  }

  void copyLogs() {
    Utils.copyText('```\n${logsContent.join('\n\n')}```', needToast: false);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('pages.setting.pages.logs.text_324408ed')),
          duration: _snackBarDisplayDuration,
        ),
      );
    }
  }

  Future<void> clearLogs() async {
    if (await LoggerUtils.clearLogs()) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(tr('pages.setting.pages.logs.text_9790c6e7')),
            duration: _snackBarDisplayDuration,
          ),
        );
        logsContent.clear();
        setState(() {});
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.viewPaddingOf(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('pages.setting.pages.logs.text_7dbac1c2')),
        actions: [
          StaticPopupMenuButton(
            itemBuilder: (_) => [
              if (kDebugMode)
                PopupMenuItem(
                  onTap: () => Timer.periodic(
                    const Duration(milliseconds: 3500),
                    (timer) {
                      Utils.reportError('Manual', StackTrace.current);
                      if (timer.tick > 3) {
                        timer.cancel();
                        if (mounted) getLog();
                      }
                    },
                  ),
                  child: Text(tr('pages.setting.pages.logs.text_a1b68096')),
                ),
              PopupMenuItem(
                onTap: () {
                  enableLog = !enableLog;
                  prefs.write(K.enableLog.to(enableLog));
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        tr('pages.setting.pages.logs.text_12b672e0', [
                          enableLog
                              ? tr('pages.setting.pages.logs.argument_8da97ddd')
                              : tr(
                                  'pages.setting.pages.logs.argument_3fd47edc',
                                ),
                        ]),
                      ),
                      duration: _snackBarDisplayDuration,
                    ),
                  );
                },
                child: Text(
                  tr('pages.setting.pages.logs.text_8cd85397', [
                    enableLog
                        ? tr('pages.setting.pages.logs.argument_3fd47edc')
                        : tr('pages.setting.pages.logs.argument_8da97ddd'),
                  ]),
                ),
              ),
              PopupMenuItem(
                onTap: copyLogs,
                child: Text(tr('pages.setting.pages.logs.text_01eeb554')),
              ),
              PopupMenuItem(
                onTap: () =>
                    PageUtils.launchURL('${Constants.sourceCodeUrl}/issues'),
                child: Text(tr('pages.setting.pages.logs.text_43dc8475')),
              ),
              PopupMenuItem(
                onTap: clearLogs,
                child: Text(tr('pages.setting.pages.logs.text_cca50ac5')),
              ),
            ],
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: logsContent.isNotEmpty || _deviceInfo != null
          ? Padding(
              padding: EdgeInsets.only(
                left: padding.left + 12,
                right: padding.right + 12,
              ),
              child: CustomScrollView(
                slivers: [
                  if (_deviceInfo != null)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const .only(bottom: 12),
                        child: _InfoCard(info: _deviceInfo!),
                      ),
                    ),
                  SliverPadding(
                    padding: EdgeInsets.only(bottom: padding.bottom + 100),
                    sliver: SliverList.separated(
                      itemCount: logsContent.length,
                      itemBuilder: (context, index) =>
                          _ReportCard(report: logsContent[index]),
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                    ),
                  ),
                ],
              ),
            )
          : scrollableError,
    );
  }
}

typedef _DeviceInfo = (
  Map<String, dynamic>,
  Map<String, dynamic>,
  Map<String, dynamic>,
);

class _InfoCard extends StatelessWidget {
  final _ExpandedItem<_DeviceInfo> info;

  const _InfoCard({required this.info});

  Widget _buildMapSection(Color color, String title, Map<String, dynamic> map) {
    if (map.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      spacing: 4,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        Text(
          title,
          style: TextStyle(fontWeight: .bold, color: color, fontSize: 15),
        ),
        ...map.entries.map(
          (entry) => Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '• ${entry.key}: ',
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
                TextSpan(text: entry.value.toString()),
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.of(context);
    return _card([
      Row(
        children: [
          Icon(Icons.info_outline, size: 22, color: colorScheme.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              tr('pages.setting.pages.logs.text_b10a4430'),
              style: const TextStyle(fontWeight: .bold, fontSize: 15),
              maxLines: 1,
              overflow: .ellipsis,
            ),
          ),
          iconButton(
            size: 34,
            iconSize: 22,
            tooltip: tr('pages.setting.pages.logs.tooltip_63d90d97'),
            onPressed: () {
              final report = Report(
                '',
                null,
                DateTime(1970),
                info.item.$1,
                info.item.$2,
                info.item.$3,
                null,
              ).formatInfo();
              Utils.copyText('```\n$report```', needToast: false);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(tr('pages.setting.pages.logs.text_ab398cbb')),
                  duration: _snackBarDisplayDuration,
                ),
              );
            },
            icon: const Icon(Icons.copy_outlined, size: 16),
          ),
          iconButton(
            size: 34,
            iconSize: 22,
            tooltip: info.isExpanded
                ? tr('pages.setting.pages.logs.tooltip_afd4b783')
                : tr('pages.setting.pages.logs.tooltip_00bd3960'),
            icon: Icon(info.isExpanded ? Icons.expand_less : Icons.expand_more),
            onPressed: () {
              info.isExpanded = !info.isExpanded;
              (context as Element).markNeedsBuild();
            },
          ),
        ],
      ),
      ListMorph(
        open: info.isExpanded,
        origin: Alignment.topRight,
        child: Builder(
          builder: (_) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildMapSection(
                colorScheme.primary,
                tr('pages.setting.pages.logs.buildmapsection_6c07bb6f'),
                info.item.$1,
              ),
              _buildMapSection(
                colorScheme.primary,
                tr('pages.setting.pages.logs.buildmapsection_31d713a6'),
                info.item.$2,
              ),
              _buildMapSection(
                colorScheme.primary,
                tr('pages.setting.pages.logs.buildmapsection_ad528e04'),
                info.item.$3,
              ),
            ],
          ),
        ),
      ),
    ]);
  }
}

class _ReportCard extends StatelessWidget {
  final _ExpandedItem<Report> report;

  const _ReportCard({required this.report});

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.of(context);
    late final stackTrace = PrettyLogPrinter.formatStackString(
      report.item.stackTrace?.toString(),
      -1,
    );
    final dateTime = DateFormatUtils.longFormatDs.format(report.item.dateTime);
    return _card([
      Row(
        crossAxisAlignment: .start,
        children: [
          Expanded(
            child: Column(
              spacing: 6,
              crossAxisAlignment: .start,
              children: [
                Text(
                  report.item.error.toString(),
                  style: const TextStyle(fontWeight: .bold, fontSize: 15),
                  maxLines: 2,
                  overflow: .ellipsis,
                ),
                Text(
                  dateTime,
                  style: TextStyle(
                    height: 1.2,
                    color: colorScheme.outline,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          iconButton(
            size: 34,
            iconSize: 22,
            tooltip: tr('pages.setting.pages.logs.tooltip_63d90d97'),
            onPressed: () {
              Utils.copyText('```\n$report```', needToast: false);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    tr('pages.setting.pages.logs.text_831e8f6d', [dateTime]),
                  ),
                  duration: _snackBarDisplayDuration,
                ),
              );
            },
            icon: const Icon(Icons.copy_outlined, size: 16),
          ),
          iconButton(
            size: 34,
            iconSize: 22,
            tooltip: report.isExpanded
                ? tr('pages.setting.pages.logs.tooltip_afd4b783')
                : tr('pages.setting.pages.logs.tooltip_00bd3960'),
            icon: Icon(
              report.isExpanded ? Icons.expand_less : Icons.expand_more,
            ),
            onPressed: () {
              report.isExpanded = !report.isExpanded;
              (context as Element).markNeedsBuild();
            },
          ),
        ],
      ),
      ListMorph(
        open: report.isExpanded,
        origin: Alignment.topRight,
        child: Builder(
          builder: (_) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 16),
              Text(
                tr('pages.setting.pages.logs.text_4e4e753b'),
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.error,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const .all(12),
                decoration: BoxDecoration(
                  color: colorScheme.surface,
                  borderRadius: const .all(.circular(8)),
                  border: .all(
                    color: colorScheme.outline.withValues(alpha: 0.5),
                  ),
                ),
                child: SelectionText(
                  report.item.error.toString(),
                  style: TextStyle(
                    fontFamily: 'Monospace',
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              // stackTrace may be null or String("null") or blank
              if (stackTrace != null && stackTrace.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  tr('pages.setting.pages.logs.text_44892798'),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: colorScheme.error,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const .all(12),
                  decoration: BoxDecoration(
                    color: colorScheme.surface,
                    borderRadius: const .all(.circular(8)),
                    border: .all(
                      color: colorScheme.outline.withValues(alpha: 0.5),
                    ),
                  ),
                  child: SelectionText.rich(
                    TextSpan(
                      children: stackTrace
                          .map(
                            (i) => TextSpan(
                              text: '$i\n',
                              style: i.contains('(package:pilinarafuture/')
                                  ? TextStyle(
                                      color: colorScheme.onSurface,
                                      fontWeight: .w600,
                                    )
                                  : TextStyle(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                            ),
                          )
                          .toList(),
                    ),
                    style: const TextStyle(
                      fontFamily: 'Monospace',
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    ]);
  }
}

Widget _card(List<Widget> contents) {
  return Card(
    child: Padding(
      padding: const .all(12),
      child: Column(crossAxisAlignment: .stretch, children: contents),
    ),
  );
}

class _ExpandedItem<T> {
  bool isExpanded = false;
  final T item;

  _ExpandedItem(this.item);

  @override
  String toString() => item.toString();
}
