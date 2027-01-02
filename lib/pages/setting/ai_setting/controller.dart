import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/services/ai_chat/ai_chat_service.dart';
import 'package:pilinarafuture/services/ai_chat/codex.dart';
import 'package:pilinarafuture/settings/ai_profiles.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/state/signals.dart';

class AiSettingController extends ViewModel {
  /// reasoning_effort 可选值，界面直接显示英文协议名，
  /// 'default' 显示为「默认」且不下发该字段
  static const reasoningEffortOptions = <String>[
    'default',
    'none',
    'minimal',
    'low',
    'medium',
    'high',
    'xhigh',
    'max',
  ];

  static String get defaultReasoningEffortLabel => tr('ai.defaultEffort');

  static String reasoningEffortLabel(String value) =>
      value == 'default' ? defaultReasoningEffortLabel : value;

  /// 当前值在选项表中的下标，未知值回退到默认档
  static int reasoningEffortIndexOf(String value) {
    final index = reasoningEffortOptions.indexOf(value);
    return index < 0 ? 0 : index;
  }

  final enableAiChat = signal(true);
  final profiles = ListSignal(<Map<String, String>>[]);
  final activeProfile = signal(0);
  int _modelRequest = 0;
  final model = signal('');
  final aiAutoScroll = signal(true);
  final reasoningEffort = signal('default');
  final modelList = ListSignal(<String>[]);
  final isLoadingModels = signal(false);
  final templates = ListSignal(<AiPromptTemplate>[]);

  late final TextEditingController apiUrlCtl;
  late final TextEditingController apiKeyCtl;
  late final TextEditingController modelCtl;

  @override
  void initialize() {
    super.initialize();
    enableAiChat.value = prefs.read(K.enableAiChat);
    final snapshot = prefs.aiProfiles;
    profiles.value = [...snapshot.items];
    activeProfile.value = snapshot.active;
    aiAutoScroll.value = prefs.read(K.aiAutoScroll);
    apiUrlCtl = TextEditingController();
    apiKeyCtl = TextEditingController();
    modelCtl = TextEditingController();
    _loadProfile();
    templates.value = AiChatService.getTemplates();
  }

  @override
  void release() {
    apiUrlCtl.dispose();
    apiKeyCtl.dispose();
    modelCtl.dispose();
    super.release();
  }

  void _resetModels() {
    _modelRequest++;
    modelList.clear();
    isLoadingModels.value = false;
  }

  void _loadProfile() {
    _resetModels();
    final profile = profiles[activeProfile.value];
    apiUrlCtl.text = profile['url'] ?? '';
    apiKeyCtl.text = profile['key'] ?? '';
    modelCtl.text = model.value = profile['model'] ?? '';
    final effort = profile['effort'];
    reasoningEffort.value = effort == null || effort == 'auto'
        ? 'default'
        : effort;
  }

  void _saveProfiles() =>
      prefs.saveAiApiProfiles(profiles, activeProfile.value);

  void selectProfile(int index) {
    activeProfile.value = index;
    _saveProfiles();
    _loadProfile();
  }

  void addProfile(String name) {
    profiles.add({'name': name});
    selectProfile(profiles.length - 1);
  }

  bool get isCodex => Codex.matches(profiles[activeProfile.value]);

  void selectCodex() {
    final index = profiles.indexWhere(Codex.matches);
    if (index >= 0) {
      selectProfile(index);
      return;
    }
    profiles.add({
      'provider': 'codex',
      'name': 'Codex',
      'url': Codex.base,
      'model': 'gpt-5.4',
    });
    selectProfile(profiles.length - 1);
  }

  void renameProfile(String name) => _saveProfileField('name', name);

  Future<void> deleteProfile() async {
    if (profiles.length <= 1) return;
    if (isCodex) {
      try {
        await Codex.instance.logout();
      } catch (_) {
        SmartDialog.showToast(tr('codex.clearFailed'));
        return;
      }
      if (disposed || !isCodex) return;
    }
    profiles.removeAt(activeProfile.value);
    selectProfile(0);
  }

  void _saveProfileField(String key, String value) {
    final index = activeProfile.value;
    profiles[index] = {...profiles[index], key: value};
    _saveProfiles();
  }

  Future<void> fetchModels() async {
    final request = ++_modelRequest;
    isLoadingModels.value = true;
    try {
      final models = await AiChatService.fetchModels();
      if (disposed || request != _modelRequest) return;
      modelList.value = models;
      if (models.isEmpty) {
        SmartDialog.showToast(
          tr('pages.setting.ai_setting.controller.showtoast_f1667d1e'),
        );
      }
    } catch (e) {
      if (!disposed && request == _modelRequest) {
        SmartDialog.showToast(
          tr('pages.setting.ai_setting.controller.showtoast_66998b87', [e]),
        );
      }
    } finally {
      if (!disposed && request == _modelRequest) {
        isLoadingModels.value = false;
      }
    }
  }

  void saveApiUrl(String value) {
    _resetModels();
    _saveProfileField('url', value);
  }

  void saveApiKey(String value) {
    _resetModels();
    _saveProfileField('key', value);
  }

  void saveModel(String value) {
    if (modelCtl.text != value) modelCtl.text = value;
    model.value = value;
    _saveProfileField('model', value);
  }

  void saveAiAutoScroll(bool value) {
    aiAutoScroll.value = value;
    prefs.write(K.aiAutoScroll.to(value));
  }

  void saveReasoningEffort(String value) {
    reasoningEffort.value = value;
    _saveProfileField('effort', value);
  }

  void addTemplate(String name, String prompt) {
    templates.add(AiPromptTemplate(name: name, prompt: prompt));
    _saveTemplates();
  }

  void updateTemplate(int index, String name, String prompt) {
    templates[index] = AiPromptTemplate(name: name, prompt: prompt);
    templates.notifyMutation();
    _saveTemplates();
  }

  void deleteTemplate(int index) {
    templates.removeAt(index);
    _saveTemplates();
  }

  void reorderTemplate(int oldIndex, int newIndex) {
    final item = templates.removeAt(oldIndex);
    templates.insert(newIndex, item);
    _saveTemplates();
  }

  void restoreDefaults() {
    templates.value = List.from(AiChatService.defaultTemplates);
    _saveTemplates();
  }

  void _saveTemplates() {
    AiChatService.saveTemplates(templates);
  }
}
