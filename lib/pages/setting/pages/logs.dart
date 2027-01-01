import 'dart:async' show Timer;

import 'package:catcher_2/utils/log_printer.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/constants.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/loading_widget.dart';
import 'package:pilinarafuture/common/widgets/selection_text.dart';
import 'package:pilinarafuture/design/menu/popup.dart';
import 'package:pilinarafuture/features/diagnostics/presentation/disclosure_card.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/services/error_reporting.dart';
import 'package:pilinarafuture/services/logger.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/date_utils.dart';
import 'package:pilinarafuture/utils/link_opener.dart';
import 'package:pilinarafuture/utils/utils.dart';

const _snackBarDisplayDuration = Duration(seconds: 1);

class LogsPage extends StatefulWidget {
  const LogsPage({
    super.key,
    this.read = LoggerUtils.readLogs,
    this.clear = LoggerUtils.clearLogs,
  });

  final Future<List<Report>> Function() read;
  final Future<bool> Function() clear;

  @override
  State<LogsPage> createState() => _LogsPageState();
}

class _LogsPageState extends State<LogsPage> {
  List<_ExpandedItem<Report>> logsContent = [];
  _ExpandedItem<_DeviceInfo>? _deviceInfo;
  Timer? _manual;
  bool _saving = false;

  @override
  void dispose() {
    _manual?.cancel();
    super.dispose();
  }

  void _testLog() {
    _manual?.cancel();
    _manual = Timer.periodic(const Duration(milliseconds: 3500), (timer) {
      Utils.reportError('Manual', StackTrace.current);
      if (timer.tick == 4) {
        timer.cancel();
        getLog();
      }
    });
  }

  Future<void> _toggleLog() async {
    if (_saving) return;
    _saving = true;
    final next = !prefs.read(K.enableLog);
    try {
      await prefs.write(K.enableLog.to(next));
      if (mounted) {
        _toast(
          context,
          tr('pages.setting.pages.logs.text_12b672e0', [
            _label(next),
          ]),
        );
      }
    } catch (_) {
      if (mounted) _toast(context, tr('settings.error'));
    } finally {
      _saving = false;
    }
  }

  String _label(bool enabled) => enabled
      ? tr('pages.setting.pages.logs.argument_8da97ddd')
      : tr('pages.setting.pages.logs.argument_3fd47edc');

  @override
  void initState() {
    super.initState();
    _initDeviceInfo();
    getLog();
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

  int _revision = 0;
  Future<void> getLog() async {
    final revision = ++_revision;
    final reports = await widget.read();
    if (!mounted || revision != _revision) return;
    setState(() {
      logsContent = reports.map(_ExpandedItem<Report>.new).toList();
    });
  }

  Future<void> copyLogs() => _copy(
    context,
    logsContent.join('\n\n'),
    tr('pages.setting.pages.logs.text_324408ed'),
  );

  Future<void> clearLogs() async {
    _manual?.cancel();
    final cleared = await widget.clear();
    if (!mounted) return;
    if (cleared) {
      _revision++;
      setState(() => logsContent = []);
    }
    _toast(
      context,
      cleared
          ? tr('pages.setting.pages.logs.text_9790c6e7')
          : tr('settings.error'),
    );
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
                PopupMenuItem<void>(
                  onTap: _testLog,
                  child: Text(tr('pages.setting.pages.logs.text_a1b68096')),
                ),
              PopupMenuItem<void>(
                onTap: _toggleLog,
                child: Text(
                  tr('pages.setting.pages.logs.text_8cd85397', [
                    _label(!prefs.read(K.enableLog)),
                  ]),
                ),
              ),
              PopupMenuItem<void>(
                onTap: copyLogs,
                child: Text(tr('pages.setting.pages.logs.text_01eeb554')),
              ),
              PopupMenuItem<void>(
                onTap: () =>
                    LinkOpener.open('${Constants.sourceCodeUrl}/issues'),
                child: Text(tr('pages.setting.pages.logs.text_43dc8475')),
              ),
              PopupMenuItem<void>(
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
    return DisclosureCard(
      expanded: info.expanded,
      header: Row(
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
        ],
      ),
      copy: () => _copy(
        context,
        Report(
          '',
          null,
          DateTime(1970),
          info.item.$1,
          info.item.$2,
          info.item.$3,
          null,
        ).formatInfo(),
        tr('pages.setting.pages.logs.text_ab398cbb'),
      ),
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
    );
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
    return DisclosureCard(
      expanded: report.expanded,
      header: Row(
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
        ],
      ),
      copy: () => _copy(
        context,
        report.toString(),
        tr('pages.setting.pages.logs.text_831e8f6d', [dateTime]),
      ),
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
    );
  }
}

void _toast(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      duration: _snackBarDisplayDuration,
    ),
  );
}

Future<void> _copy(BuildContext context, String value, String success) async {
  try {
    await Utils.copyText('```\n$value```', needToast: false);
  } catch (_) {
    if (context.mounted) _toast(context, tr('upload.copyFailed'));
    return;
  }
  if (context.mounted) _toast(context, success);
}

class _ExpandedItem<T> {
  final expanded = signal(false);
  final T item;

  _ExpandedItem(this.item);

  @override
  String toString() => item.toString();
}
