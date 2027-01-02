import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/entry.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/option_item.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/features/player/data/cdn_probe.dart';
import 'package:pilinarafuture/features/player/presentation/cdn_node_dialog.dart';
import 'package:pilinarafuture/features/player/presentation/probe_result.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/video/cdn_type.dart';
import 'package:pilinarafuture/models/video/play/url.dart';
import 'package:pilinarafuture/settings/cdn.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/utils/cdn_node_store.dart';
import 'package:pilinarafuture/utils/video_utils.dart';

Future<bool> applyCdnSelectResult(
  CdnSelectResult result, {
  String toastSuffix = '',
}) async {
  if (!await saveLocalChange(() => prefs.chooseCdn(result))) return false;
  SmartDialog.showToast(switch (result) {
    CdnBuiltinResult(:final service) => tr(
      'pages.setting.widgets.cdn_select_dialog.showtoast_68cdc7e5',
      [service.desc, toastSuffix],
    ),
    CdnCustomResult(:final host) => tr(
      'pages.setting.widgets.cdn_select_dialog.showtoast_8f80b24f',
      [host, toastSuffix],
    ),
    CdnClearCustomResult() => tr(
      'pages.setting.widgets.cdn_select_dialog.showtoast_e2460802',
      [toastSuffix],
    ),
  });
  return true;
}

class CdnSelectDialog extends StatefulWidget {
  const CdnSelectDialog({
    super.key,
    this.sample,
    this.uposOnly = false,
    this.speedTest,
  });

  final BaseItem? sample;
  final bool uposOnly;
  final bool? speedTest;

  @override
  State<CdnSelectDialog> createState() => _CdnSelectDialogState();
}

class _CdnSelectDialogState extends State<CdnSelectDialog> {
  late final bool _cdnSpeedTest =
      widget.speedTest ?? prefs.read(K.cdnSpeedTest);
  Iterable<CDNService> get _services => widget.uposOnly
      ? CDNService.values.where((service) => service.host != null)
      : CDNService.values;
  CdnProbe? _tester;
  late final List<ValueNotifier<String?>> _speedResults;

  @override
  void initState() {
    super.initState();
    if (_cdnSpeedTest) {
      _tester = CdnProbe(sample: widget.sample);
      _speedResults = List.generate(
        CDNService.values.length,
        (_) => ValueNotifier<String?>(null),
      );
      _testAll();
    }
  }

  @override
  void dispose() {
    _tester?.dispose();
    if (_cdnSpeedTest) {
      for (final notifier in _speedResults) {
        notifier.dispose();
      }
    }
    super.dispose();
  }

  Future<void> _testAll() async {
    final tester = _tester!;
    await Future.wait(
      _services.map((service) async {
        final result = await tester.test(
          (sample) => VideoUtils.getCdnUrl(
            sample.playUrls,
            defaultCDNService: service,
            applyCustomCDN: false,
          ),
        );
        if (!mounted) return;
        _speedResults[service.index].value = describeProbe(result);
      }),
    );
  }

  Future<void> _pickNode() async {
    final host = await showAppDialog<String>(
      context: context,
      builder: (context) =>
          CdnNodeDialog(sample: _tester?.sample ?? widget.sample),
    );
    if (host != null && mounted) {
      finishRoute(context, CdnCustomResult(host));
    }
  }

  Future<void> _inputCustom() async {
    final host = await showAppDialog<String>(
      context: context,
      builder: (context) => _CdnInputDialog(initialValue: prefs.customCdnHost),
    );
    if (host != null && mounted) {
      finishRoute(context, CdnCustomResult(host));
    }
  }

  @override
  Widget build(BuildContext context) {
    final customHost = widget.uposOnly ? null : prefs.customCdnHost;
    final selected = widget.uposOnly ? prefs.bangumiUpos : prefs.cdnService;
    return AlertDialog(
      clipBehavior: Clip.hardEdge,
      title: Text(
        widget.uposOnly
            ? (_cdnSpeedTest
                  ? tr('pages.setting.widgets.cdn_select_dialog.text_1c30689d')
                  : tr('pages.setting.widgets.cdn_select_dialog.text_4d3bab32'))
            : tr('pages.setting.widgets.cdn_select_dialog.text_7121f01e'),
      ),
      constraints: const BoxConstraints.tightFor(width: 320),
      contentPadding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (customHost != null) ...[
              M3eOptionItem(
                selected: true,
                selectionControl: true,
                title: Text(
                  CdnNodeStore.labelOf(customHost) ??
                      tr(
                        'pages.setting.widgets.cdn_select_dialog.text_75a6a164',
                      ),
                ),
                subtitle: Text(
                  customHost,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: IconButton(
                  tooltip: tr(
                    'pages.setting.widgets.cdn_select_dialog.tooltip_8f9427b7',
                  ),
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.close),
                  onPressed: () =>
                      finishRoute(context, const CdnClearCustomResult()),
                ),
              ),
              const SizedBox(height: 8),
            ],
            if (widget.uposOnly)
              M3eOptionItem(
                selected: selected == null,
                selectionControl: true,
                title: Text(
                  tr('pages.setting.widgets.cdn_select_dialog.text_0f0aaedd'),
                ),
                onTap: () => finishRoute(context, const CdnClearCustomResult()),
              ),
            for (final service in _services)
              M3eOptionItem(
                selected: customHost == null && service == selected,
                selectionControl: true,
                title: Text(service.desc),
                subtitle: _cdnSpeedTest
                    ? ValueListenableBuilder(
                        valueListenable: _speedResults[service.index],
                        builder: (context, value, _) => EntryFade(
                          key: ValueKey(value),
                          child: Text(
                            value ??
                                tr(
                                  'pages.setting.widgets.cdn_select_dialog.text_fdac5c4e',
                                ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                    : null,
                onTap: () => finishRoute(context, CdnBuiltinResult(service)),
              ),
            if (!widget.uposOnly) ...[
              const SizedBox(height: 8),
              const Divider(height: 1, indent: 8, endIndent: 8),
              const SizedBox(height: 8),
              M3eOptionItem(
                leading: const Icon(Icons.travel_explore_outlined),
                title: Text(
                  tr('pages.setting.widgets.cdn_select_dialog.text_c1449dae'),
                ),
                subtitle: Text(
                  tr('pages.setting.widgets.cdn_select_dialog.text_5201364b'),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: _pickNode,
              ),
              M3eOptionItem(
                leading: const Icon(Icons.edit_outlined),
                title: Text(
                  tr('pages.setting.widgets.cdn_select_dialog.text_c6dd40c3'),
                ),
                subtitle: Text(
                  tr('pages.setting.widgets.cdn_select_dialog.text_6426f186'),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: _inputCustom,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CdnInputDialog extends StatefulWidget {
  const _CdnInputDialog({this.initialValue});

  final String? initialValue;

  @override
  State<_CdnInputDialog> createState() => _CdnInputDialogState();
}

class _CdnInputDialogState extends State<_CdnInputDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialValue ?? '',
  );
  String? _errorText;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onConfirm() {
    final host = VideoUtils.normalizeCustomCDNHost(_controller.text);
    if (host == null) {
      setState(() => _errorText = tr('cdn.invalid'));
      return;
    }
    finishRoute(context, host);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: Text(tr('pages.setting.widgets.cdn_select_dialog.text_7bed873a')),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: InputDecoration(
          hintText: tr(
            'pages.setting.widgets.cdn_select_dialog.hinttext_6fe68487',
          ),
          helperText: tr(
            'pages.setting.widgets.cdn_select_dialog.helpertext_747ee415',
          ),
          errorText: _errorText,
        ),
        onChanged: (_) {
          if (_errorText != null) {
            setState(() => _errorText = null);
          }
        },
        onSubmitted: (_) => _onConfirm(),
      ),
      actions: [
        TextButton(
          onPressed: () => dismissRoute(context),
          child: Text(
            tr('pages.setting.widgets.cdn_select_dialog.text_2cd0f3be'),
            style: TextStyle(color: ColorScheme.of(context).outline),
          ),
        ),
        TextButton(
          onPressed: _onConfirm,
          child: Text(
            tr('pages.setting.widgets.cdn_select_dialog.text_fac2a67a'),
          ),
        ),
      ],
    );
  }
}
