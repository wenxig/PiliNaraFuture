import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/node_slider.dart';
import 'package:pilinarafuture/design/menu/popup.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/article/listen/microsoft_catalog.dart';
import 'package:pilinarafuture/pages/article/listen/qwen_catalog.dart';
import 'package:pilinarafuture/pages/article/listen/settings.dart';
import 'package:pilinarafuture/pages/article/listen/speech_cache.dart';
import 'package:pilinarafuture/pages/article/listen/synthesizer.dart';
import 'package:pilinarafuture/pages/article/listen/voice.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/settings/settings.dart';

class ArticleSpeechSettingsPage extends StatefulWidget {
  const ArticleSpeechSettingsPage({
    super.key,
    required this.settings,
    required this.synthesizer,
    required this.onSave,
    this.onCacheCleared,
  });
  final ArticleSpeechSettings settings;
  final ArticleSynthesizer synthesizer;
  final Future<void> Function(ArticleSpeechSettings) onSave;
  final void Function()? onCacheCleared;
  @override
  State<ArticleSpeechSettingsPage> createState() =>
      _ArticleSpeechSettingsPageState();
}

class _ArticleSpeechSettingsPageState extends State<ArticleSpeechSettingsPage> {
  late SpeechProvider provider = widget.settings.provider;
  final _speechCache = ArticleSpeechCache();
  late int _cacheLimitMb = ArticleSpeechCache.configuredLimitMb();
  int? _cacheBytes;
  bool _cacheBusy = false;
  String? _cacheError;
  final _fields = <String, TextEditingController>{};
  List<String> engines = [];
  List<Map<String, String>> voices = [];
  bool busy = false;
  bool catalogLoading = false;
  List<SpeechVoice> qwenVoices = [];
  String? catalogError;
  List<SpeechVoice> microsoftVoices = [];
  bool microsoftLoading = false;
  String? microsoftError;
  String? error;
  late String engine = widget.settings.systemEngine;
  late String voice = widget.settings.systemVoice;
  late String locale = widget.settings.systemLocale;
  late int qwenPrefetchParagraphs = widget.settings.qwenPrefetchParagraphs
      .clamp(0, ArticleSpeechSettings.maxQwenPrefetchParagraphs);

  @override
  void initState() {
    super.initState();
    final s = widget.settings;
    error = s.credentialsError;
    final values = {
      ...s.credentials,
      'microsoftVoice': s.microsoftVoice,
      'microsoftLocale': s.microsoftLocale,
      'qwenVoice': s.qwenVoice,
      'qwenModel': s.qwenModel,
      'qwenEndpoint': s.qwenEndpoint,
    };
    for (final key in [
      'microsoftVoice',
      'microsoftLocale',
      'qwenKey',
      'qwenVoice',
      'qwenModel',
      'qwenEndpoint',
    ]) {
      _fields[key] = TextEditingController(text: values[key] ?? '');
    }
    unawaited(_refreshCacheSize());
    if (provider == SpeechProvider.system) _loadVoices();
    if (provider == SpeechProvider.qwen) _loadQwenCatalog();
    if (provider == SpeechProvider.microsoftDemo) _loadMicrosoftCatalog();
  }

  Future<void> _refreshCacheSize() async {
    try {
      final bytes = await _speechCache.sizeBytes();
      if (mounted) {
        setState(() {
          _cacheBytes = bytes;
          _cacheError = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _cacheError = tr(
            'pages.article.listen.settings_view.label_e32aab43',
          ),
        );
      }
    }
  }

  String _formatSize(int bytes) {
    final mb = bytes / (1024 * 1024);
    return mb >= 1024
        ? '${(mb / 1024).toStringAsFixed(2)} GB'
        : '${mb.toStringAsFixed(1)} MB';
  }

  Future<void> _setCacheLimit(int value) async {
    try {
      await prefs.write(K.articleSpeechCacheLimitMb.to(value));
      await _speechCache.enforceLimit();
      await _refreshCacheSize();
    } catch (_) {
      if (mounted) {
        setState(
          () => _cacheError = tr(
            'pages.article.listen.settings_view.label_de30defc',
          ),
        );
      }
    }
  }

  Future<void> _clearSpeechCache() async {
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('pages.article.listen.settings_view.text_0662d2cd')),
        content: Text(tr('pages.article.listen.settings_view.text_5d9615c8')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('pages.article.listen.settings_view.text_2cd0f3be')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr('pages.article.listen.settings_view.text_9d2998cc')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _cacheBusy = true);
    try {
      await _speechCache.clear();
      widget.onCacheCleared?.call();
      await _refreshCacheSize();
    } catch (_) {
      if (mounted) {
        setState(
          () => _cacheError = tr(
            'pages.article.listen.settings_view.label_11da51c6',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _cacheBusy = false);
    }
  }

  Future<void> _loadQwenCatalog() async {
    if (catalogLoading) return;
    setState(() {
      catalogLoading = true;
      catalogError = null;
      if (qwenVoices.isEmpty) qwenVoices = QwenVoiceCatalog.cached();
    });
    try {
      final result = await QwenVoiceCatalog.fetch();
      if (mounted) setState(() => qwenVoices = result);
    } catch (_) {
      if (mounted) {
        setState(
          () => catalogError = qwenVoices.isEmpty
              ? tr('speech.catalogFailed')
              : tr('speech.stale'),
        );
      }
    } finally {
      if (mounted) setState(() => catalogLoading = false);
    }
  }

  Future<void> _pickQwenModel() async {
    final models = qwenVoices.map((e) => e.model).toSet().toList();
    final selected = await showAppDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(tr('pages.article.listen.settings_view.text_1b9a106b')),
        children: [
          for (final model in models)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, model),
              child: Text(
                tr('pages.article.listen.settings_view.text_a8f00084', [
                  model,
                  qwenVoices.where((e) => e.model == model).length,
                ]),
              ),
            ),
        ],
      ),
    );
    if (selected == null || !mounted) return;
    setState(() {
      _fields['qwenModel']!.text = selected;
      final choices = qwenVoices.where((e) => e.model == selected);
      if (!choices.any((e) => e.id == _fields['qwenVoice']!.text.trim())) {
        _fields['qwenVoice']!.text = choices.first.id;
      }
      if (!_fields['qwenEndpoint']!.text.startsWith('wss://')) {
        _fields['qwenEndpoint']!.text = ArticleSpeechSettings().qwenEndpoint;
      }
    });
    await _pickQwenVoice();
  }

  Future<void> _pickQwenVoice() async {
    final model = _fields['qwenModel']!.text.trim();
    final candidates = qwenVoices.where((e) => e.model == model).toList();
    if (candidates.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('pages.article.listen.settings_view.text_12669e2a')),
        ),
      );
      return;
    }
    final selected = await _chooseVoice(candidates, tr('speech.qwen'));
    if (selected == null || !mounted) return;
    setState(() => _fields['qwenVoice']!.text = selected.id);
  }

  Future<SpeechVoice?> _chooseVoice(
    List<SpeechVoice> candidates,
    String title,
  ) {
    var query = '';
    var gender = '';
    return showAppDialog<SpeechVoice>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) {
          final filtered = candidates.where((voice) {
            final matchesGender = gender.isEmpty || voice.gender == gender;
            return matchesGender &&
                [
                  voice.name,
                  voice.id,
                  voice.gender,
                  voice.style,
                  voice.age,
                  voice.locale,
                ].join(' ').toLowerCase().contains(query.toLowerCase());
          }).toList();
          return AlertDialog(
            title: Text(title),
            content: SizedBox(
              width: 600,
              height: MediaQuery.sizeOf(context).height * .55,
              child: Column(
                children: [
                  TextField(
                    decoration: InputDecoration(
                      labelText: tr(
                        'pages.article.listen.settings_view.labeltext_5eb0862f',
                      ),
                    ),
                    onChanged: (value) => update(() => query = value),
                  ),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final value in ['', '女', '男'])
                        ChoiceChip(
                          label: Text(
                            value.isEmpty
                                ? tr(
                                    'pages.article.listen.settings_view.text_5c55a679',
                                  )
                                : value,
                          ),
                          selected: gender == value,
                          onSelected: (_) => update(() => gender = value),
                        ),
                    ],
                  ),
                  Expanded(
                    child: filtered.isEmpty
                        ? Center(
                            child: Text(
                              tr(
                                'pages.article.listen.settings_view.text_d1d5bbf5',
                              ),
                            ),
                          )
                        : ListView.builder(
                            itemCount: filtered.length,
                            itemBuilder: (context, index) {
                              final voice = filtered[index];
                              return ListTile(
                                title: Text(voice.name),
                                subtitle: Text(
                                  tr(
                                    'pages.article.listen.settings_view.text_f48efafa',
                                    [
                                      voice.id,
                                      voice.gender.isEmpty
                                          ? tr(
                                              'pages.article.listen.settings_view.argument_97cdcdb8',
                                            )
                                          : voice.gender,
                                      voice.age.isEmpty
                                          ? tr(
                                              'pages.article.listen.settings_view.argument_97cdcdb8',
                                            )
                                          : voice.age,
                                      voice.style.isEmpty
                                          ? tr(
                                              'pages.article.listen.settings_view.argument_97cdcdb8',
                                            )
                                          : voice.style,
                                    ],
                                  ),
                                ),
                                onTap: () => Navigator.pop(context, voice),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  tr('pages.article.listen.settings_view.text_2cd0f3be'),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _loadMicrosoftCatalog() async {
    if (microsoftLoading) return;
    setState(() {
      microsoftLoading = true;
      microsoftError = null;
      if (microsoftVoices.isEmpty) {
        microsoftVoices = MicrosoftDemoCatalog.cached();
      }
    });
    try {
      final voices = await MicrosoftDemoCatalog.fetch();
      if (mounted) setState(() => microsoftVoices = voices);
    } catch (_) {
      if (mounted) {
        setState(
          () => microsoftError = microsoftVoices.isEmpty
              ? tr('speech.microsoftFailed')
              : tr('speech.stale'),
        );
      }
    } finally {
      if (mounted) setState(() => microsoftLoading = false);
    }
  }

  Future<void> _pickMicrosoftVoice() async {
    final selected = await _chooseVoice(
      microsoftVoices,
      tr('speech.microsoft'),
    );
    if (selected == null || !mounted) return;
    setState(() {
      _fields['microsoftVoice']!.text = selected.id;
      _fields['microsoftLocale']!.text = selected.locale;
    });
  }

  Future<void> _loadVoices() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final tts = widget.synthesizer.system;
      if (PlatformUtils.isAndroid) {
        engines = List<String>.from(
          await tts.getEngines.timeout(const Duration(seconds: 10)) as List,
        );
        if (!engines.contains(engine)) engine = '';
        final selectedEngine = engine.isEmpty
            ? await tts.getDefaultEngine.timeout(const Duration(seconds: 10))
                  as String?
            : engine;
        if (selectedEngine != null && selectedEngine.isNotEmpty) {
          await widget.synthesizer
              .useSystemEngine(selectedEngine)
              .timeout(const Duration(seconds: 10));
        }
      }
      final result =
          await tts.getVoices.timeout(const Duration(seconds: 10)) as List;
      voices = result
          .map((e) => Map<String, String>.from(e as Map))
          .where((e) => e['name'] != null && e['locale'] != null)
          .toList();
    } catch (_) {
      error = tr('speech.systemFailed');
    }
    if (mounted) setState(() => busy = false);
  }

  String value(String key) => _fields[key]!.text.trim();
  Future<void> _preview() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.synthesizer.previewSystem(
        ArticleSpeechSettings()
          ..systemEngine = engine
          ..systemVoice = voice
          ..systemLocale = locale,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('pages.article.listen.settings_view.text_af939124'),
            ),
          ),
        );
      }
    } catch (failure) {
      error = failure is StateError
          ? failure.message.toString()
          : tr('speech.previewFailed');
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error!)));
      }
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> _openSystemSettings() async {
    try {
      await const MethodChannel('PiliNaraFuture')
          .invokeMethod<void>('openTtsSettings');
    } catch (_) {
      if (mounted) setState(() => error = tr('speech.settingsFailed'));
    }
  }

  Widget field(String key, String label, {bool secret = false}) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: TextField(
      controller: _fields[key],
      obscureText: secret,
      autocorrect: !secret,
      enableSuggestions: !secret,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
    ),
  );

  Future<void> _save() async {
    setState(() {
      busy = true;
      error = null;
    });
    final requiredFields = switch (provider) {
      SpeechProvider.system => <String>[],
      SpeechProvider.microsoftDemo => ['microsoftVoice', 'microsoftLocale'],
      SpeechProvider.qwen => [
        'qwenKey',
        'qwenVoice',
        'qwenModel',
        'qwenEndpoint',
      ],
    };
    if (requiredFields.any((key) => value(key).isEmpty)) {
      setState(() {
        busy = false;
        error = tr('speech.incomplete');
      });
      return;
    }
    final s = ArticleSpeechSettings()
      ..credentialsError = widget.settings.credentialsError
      ..provider = provider
      ..systemEngine = engine
      ..systemVoice = voice
      ..systemLocale = locale
      ..rate = widget.settings.rate
      ..microsoftVoice = value('microsoftVoice')
      ..microsoftLocale = value('microsoftLocale')
      ..qwenVoice = value('qwenVoice')
      ..qwenModel = value('qwenModel')
      ..qwenPrefetchParagraphs = qwenPrefetchParagraphs
      ..qwenEndpoint = value('qwenEndpoint')
      ..credentials = {'qwenKey': value('qwenKey')};
    try {
      await widget.onSave(s);
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() {
          busy = false;
          error = tr('speech.saveFailed');
        });
      }
    }
  }

  @override
  void dispose() {
    for (final controller in _fields.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(tr('pages.article.listen.settings_view.text_bf87751e')),
      actions: [
        TextButton(
          onPressed: busy ? null : _save,
          child: Text(tr('pages.article.listen.settings_view.text_a3030bf8')),
        ),
      ],
    ),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (widget.settings.credentialsError != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Text(
              widget.settings.credentialsError!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        MorphDropdown<SpeechProvider>(
          value: provider,
          decoration: InputDecoration(
            labelText: tr(
              'pages.article.listen.settings_view.labeltext_f48b7aa7',
            ),
          ),
          items: [
            for (final p in SpeechProvider.values)
              DropdownMenuItem(value: p, child: Text(p.label)),
          ],
          onChanged: busy
              ? null
              : (p) {
                  setState(() => provider = p!);
                  if (provider == SpeechProvider.system) _loadVoices();
                  if (provider == SpeechProvider.qwen) _loadQwenCatalog();
                  if (provider == SpeechProvider.microsoftDemo) {
                    _loadMicrosoftCatalog();
                  }
                },
        ),
        const SizedBox(height: 20),
        if (provider == SpeechProvider.system) ...[
          if (PlatformUtils.isAndroid)
            MorphDropdown<String>(
              key: ValueKey('engine:$engine'),
              value: engines.contains(engine) ? engine : '',
              decoration: InputDecoration(
                labelText: tr(
                  'pages.article.listen.settings_view.labeltext_9fadbe31',
                ),
              ),
              items: [
                DropdownMenuItem(
                  value: '',
                  child: Text(
                    tr('pages.article.listen.settings_view.text_04b77083'),
                  ),
                ),
                for (final name in engines)
                  DropdownMenuItem(
                    value: name,
                    child: Text(name, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: busy
                  ? null
                  : (v) {
                      setState(() {
                        engine = v!;
                        voice = '';
                      });
                      _loadVoices();
                    },
              isExpanded: true,
            ),
          const SizedBox(height: 16),
          MorphDropdown<String>(
            key: ValueKey('voice:$engine:${voices.length}'),
            value: voices.any((e) => e['name'] == voice) ? voice : '',
            decoration: InputDecoration(
              labelText: tr(
                'pages.article.listen.settings_view.labeltext_6ab9d2bd',
              ),
            ),
            items: [
              DropdownMenuItem(
                value: '',
                child: Text(
                  tr('pages.article.listen.settings_view.text_c5020c25'),
                ),
              ),
              for (final item in {
                for (final item in voices) item['name']!: item,
              }.values)
                DropdownMenuItem(
                  value: item['name'],
                  child: Text(
                    '${item['name']}（${item['locale']}）',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            isExpanded: true,
            onChanged: busy
                ? null
                : (v) => setState(() {
                    voice = v!;
                    locale =
                        voices
                            .where((e) => e['name'] == v)
                            .firstOrNull?['locale'] ??
                        'zh-CN';
                  }),
          ),
          const SizedBox(height: 16),
          Text(tr('pages.article.listen.settings_view.text_6dd2e476')),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: busy ? null : _preview,
            icon: const Icon(Icons.play_arrow),
            label: Text(tr('pages.article.listen.settings_view.text_e9ed6a1d')),
          ),
          if (PlatformUtils.isAndroid)
            TextButton.icon(
              onPressed: _openSystemSettings,
              icon: const Icon(Icons.settings),
              label: Text(
                tr('pages.article.listen.settings_view.text_1498cf65'),
              ),
            ),
        ],
        if (provider == SpeechProvider.microsoftDemo) ...[
          Wrap(
            spacing: 8,
            children: [
              OutlinedButton(
                onPressed: microsoftVoices.isEmpty ? null : _pickMicrosoftVoice,
                child: Text(
                  tr('pages.article.listen.settings_view.text_74c516c0'),
                ),
              ),
              TextButton(
                onPressed: microsoftLoading ? null : _loadMicrosoftCatalog,
                child: Text(
                  microsoftLoading
                      ? tr('pages.article.listen.settings_view.text_5b16de4b')
                      : tr('pages.article.listen.settings_view.text_8a9d92a2'),
                ),
              ),
            ],
          ),
          if (microsoftError != null) Text(microsoftError!),
          field(
            'microsoftVoice',
            tr('pages.article.listen.settings_view.field_015c8916'),
          ),
          field(
            'microsoftLocale',
            tr('pages.article.listen.settings_view.field_ff6f2a62'),
          ),
        ],
        if (provider == SpeechProvider.qwen) ...[
          field('qwenKey', 'DashScope API Key', secret: true),
          field(
            'qwenEndpoint',
            tr('pages.article.listen.settings_view.field_ac824182'),
          ),
          Wrap(
            spacing: 8,
            children: [
              OutlinedButton(
                onPressed: qwenVoices.isEmpty ? null : _pickQwenModel,
                child: Text(
                  tr('pages.article.listen.settings_view.text_1afed6a8'),
                ),
              ),
              OutlinedButton(
                onPressed: qwenVoices.isEmpty ? null : _pickQwenVoice,
                child: Text(
                  tr('pages.article.listen.settings_view.text_74c516c0'),
                ),
              ),
              TextButton(
                onPressed: catalogLoading ? null : _loadQwenCatalog,
                child: Text(
                  catalogLoading
                      ? tr('pages.article.listen.settings_view.text_5b16de4b')
                      : tr('pages.article.listen.settings_view.text_d4beed62'),
                ),
              ),
            ],
          ),
          Text(tr('pages.article.listen.settings_view.text_e6f6d5d1')),
          if (catalogError != null) Text(catalogError!),
          field(
            'qwenModel',
            tr('pages.article.listen.settings_view.field_debd7b2c'),
          ),
          field(
            'qwenVoice',
            tr('pages.article.listen.settings_view.field_8acb9387'),
          ),
          const SizedBox(height: 12),
          Text(
            tr('pages.article.listen.settings_view.text_aecae274', [
              qwenPrefetchParagraphs,
            ]),
          ),
          NodeSlider(
            min: 0,
            max: ArticleSpeechSettings.maxQwenPrefetchParagraphs.toDouble(),
            divisions: ArticleSpeechSettings.maxQwenPrefetchParagraphs,
            value: qwenPrefetchParagraphs.toDouble(),
            label: tr('pages.article.listen.settings_view.label_0a9c249a', [
              qwenPrefetchParagraphs,
            ]),
            onChanged: busy
                ? null
                : (value) =>
                      setState(() => qwenPrefetchParagraphs = value.round()),
          ),
          Text(tr('pages.article.listen.settings_view.text_685a53fa')),
        ],
        if (provider == SpeechProvider.qwen)
          Text(tr('pages.article.listen.settings_view.text_46290111')),
        const SizedBox(height: 24),
        Text(
          tr('pages.article.listen.settings_view.text_fdd70a73'),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Text(
          tr('pages.article.listen.settings_view.text_f8250e6f', [
            _cacheLimitMb >= 1024
                ? '${(_cacheLimitMb / 1024).toStringAsFixed(2)} GB'
                : '$_cacheLimitMb MB',
          ]),
        ),
        Slider(
          min: ArticleSpeechCache.minLimitMb.toDouble(),
          max: ArticleSpeechCache.maxLimitMb.toDouble(),
          divisions: 231,
          value: _cacheLimitMb.toDouble(),
          label: '$_cacheLimitMb MB',
          onChanged: _cacheBusy
              ? null
              : (value) => setState(() => _cacheLimitMb = value.round()),
          onChangeEnd: (value) => unawaited(_setCacheLimit(value.round())),
        ),
        Text(
          _cacheBytes == null
              ? tr('pages.article.listen.settings_view.text_90b89241')
              : tr('pages.article.listen.settings_view.text_53aece11', [
                  _formatSize(_cacheBytes!),
                ]),
        ),
        if (_cacheError != null)
          Text(
            _cacheError!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: _cacheBusy ? null : _clearSpeechCache,
            icon: const Icon(Icons.delete_outline),
            label: Text(tr('pages.article.listen.settings_view.text_8b28b485')),
          ),
        ),
        if (busy)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Text(
              error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
      ],
    ),
  );
}

Future<void> showArticleSpeechSettings(BuildContext context) async {
  final synthesizer = ArticleSynthesizer();
  SmartDialog.showLoading<void>(
    msg: tr('pages.article.listen.settings_view.msg_e114a008'),
  );
  try {
    final settings = await ArticleSpeechSettings.load();
    await SmartDialog.dismiss<void>(status: SmartStatus.loading);
    if (!context.mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ArticleSpeechSettingsPage(
          settings: settings,
          synthesizer: synthesizer,
          onSave: (value) => value.save(),
        ),
      ),
    );
  } catch (_) {
    SmartDialog.showToast(
      tr('pages.article.listen.settings_view.showtoast_9ada3c10'),
    );
  } finally {
    await SmartDialog.dismiss<void>(status: SmartStatus.loading);
    await synthesizer.dispose();
  }
}
