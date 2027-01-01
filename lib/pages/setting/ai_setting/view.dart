import 'package:dio/dio.dart' show CancelToken, DioException;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;
import 'package:url_launcher/url_launcher.dart';

import 'package:pilinarafuture/design/menu/popup.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/setting/ai_setting/controller.dart';
import 'package:pilinarafuture/pages/setting/widgets/searchable_picker.dart';
import 'package:pilinarafuture/pages/setting/widgets/settings_slider.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/services/ai_chat/codex.dart';
import 'package:pilinarafuture/settings/settings.dart';

/// M3 Filled 文本域：容器用 surfaceContainerHighest 填充、无描边，
/// 只有底部 active indicator（聚焦时为主题色），标签浮动在填充内，
/// 不在边框上开洞
InputDecoration _filledDecoration(
  ColorScheme colorScheme, {
  String? labelText,
  String? hintText,
  String? helperText,
  int? helperMaxLines,
  bool? alignLabelWithHint,
  Widget? prefixIcon,
  Widget? suffixIcon,
}) => InputDecoration(
  labelText: labelText,
  hintText: hintText,
  helperText: helperText,
  helperMaxLines: helperMaxLines,
  alignLabelWithHint: alignLabelWithHint,
  filled: true,
  fillColor: colorScheme.surfaceContainerHighest,
  border: const UnderlineInputBorder(),
  prefixIcon: prefixIcon,
  suffixIcon: suffixIcon,
);

class AiSettingPage extends StatefulWidget {
  const AiSettingPage({super.key});

  @override
  State<AiSettingPage> createState() => _AiSettingPageState();
}

class _AiSettingPageState extends State<AiSettingPage> with ModelOwner {
  late final AiSettingController controller;

  @override
  void initState() {
    super.initState();
    controller = own(AiSettingController());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(tr('pages.setting.ai_setting.view.text_68049e0a')),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          // 总开关
          SignalBuilder(
            builder: (_) => SwitchListTile(
              title: Text(tr('pages.setting.ai_setting.view.text_51d1e14b')),
              subtitle: Text(tr('pages.setting.ai_setting.view.text_bc63280e')),
              value: controller.enableAiChat.value,
              onChanged: (value) {
                controller.enableAiChat.value = value;
                prefs.write(K.enableAiChat.to(value));
              },
            ),
          ),
          const SizedBox(height: 16),

          // API 配置
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          tr('pages.setting.ai_setting.view.text_0313d168'),
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => _showProfileName(context, controller),
                        icon: const Icon(Icons.add),
                        label: Text(
                          tr('pages.setting.ai_setting.view.text_0006d696'),
                        ),
                      ),
                    ],
                  ),
                  SignalBuilder(
                    builder: (_) {
                      final active = controller.activeProfile.value;
                      return Row(
                        children: [
                          Expanded(
                            child: MorphDropdown<int>(
                              isExpanded: true,
                              value: active,
                              items: [
                                for (final (index, profile)
                                    in controller.profiles.indexed)
                                  DropdownMenuItem(
                                    value: index,
                                    child: Text(
                                      profile['name'] ??
                                          tr(
                                            'pages.setting.ai_setting.view.text_0313d168',
                                          ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                              ],
                              onChanged: (index) {
                                if (index != null && index != active) {
                                  controller.selectProfile(index);
                                }
                              },
                            ),
                          ),
                          IconButton(
                            tooltip: tr(
                              'pages.setting.ai_setting.view.tooltip_8ef76ee0',
                            ),
                            onPressed: () => _showProfileName(
                              context,
                              controller,
                              currentName: controller.profiles[active]['name'],
                            ),
                            icon: const Icon(Icons.edit_outlined),
                          ),
                          IconButton(
                            tooltip: tr(
                              'pages.setting.ai_setting.view.tooltip_49b82b04',
                            ),
                            onPressed: controller.profiles.length > 1
                                ? () async {
                                    final confirmed = await showAppDialog<bool>(
                                      context: context,
                                      builder: (context) => AlertDialog(
                                        title: Text(
                                          tr(
                                            'pages.setting.ai_setting.view.text_da89a142',
                                          ),
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () =>
                                                Navigator.pop(context),
                                            child: Text(
                                              tr(
                                                'pages.setting.ai_setting.view.text_2cd0f3be',
                                              ),
                                            ),
                                          ),
                                          TextButton(
                                            onPressed: () =>
                                                Navigator.pop(context, true),
                                            child: Text(
                                              tr(
                                                'pages.setting.ai_setting.view.text_2f9daa82',
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                    if (context.mounted && confirmed == true) {
                                      controller.deleteProfile();
                                    }
                                  }
                                : null,
                            icon: const Icon(Icons.delete_outline),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  SignalBuilder(
                    builder: (_) {
                      if (controller.isCodex) {
                        return _CodexAccount(controller: controller);
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TextField(
                            controller: controller.apiUrlCtl,
                            decoration: _filledDecoration(
                              colorScheme,
                              labelText: tr(
                                'pages.setting.ai_setting.view.labeltext_03b11112',
                              ),
                              hintText: 'https://api.example.com/v1',
                              helperText: tr(
                                'pages.setting.ai_setting.view.helpertext_66da6694',
                              ),
                              helperMaxLines: 3,
                              prefixIcon: const Icon(Icons.link),
                            ),
                            onChanged: controller.saveApiUrl,
                          ),
                          const SizedBox(height: 12),
                          SignalBuilder(
                            builder: (_) => _ApiKeyField(
                              key: ValueKey(controller.activeProfile.value),
                              controller: controller,
                            ),
                          ),
                          if (!kIsWeb)
                            TextButton.icon(
                              onPressed: controller.selectCodex,
                              icon: const Icon(Icons.account_circle_outlined),
                              label: Text(tr('codex.use')),
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // 模型配置
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        tr('pages.setting.ai_setting.view.text_8cbcf741'),
                        style: theme.textTheme.titleMedium,
                      ),
                      const Spacer(),
                      SignalBuilder(
                        builder: (_) => controller.isLoadingModels.value
                            // 与 IconButton 等高的占位，避免标题行跳动
                            ? const Padding(
                                padding: EdgeInsets.all(10),
                                child: SizedBox.square(
                                  dimension: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                              )
                            // 低频辅助操作，用最低强调的 Standard 样式，
                            // 不抢卡片视觉重心
                            : IconButton(
                                icon: const Icon(Icons.refresh),
                                tooltip: tr(
                                  'pages.setting.ai_setting.view.tooltip_22572a98',
                                ),
                                onPressed: controller.fetchModels,
                              ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SignalBuilder(
                    builder: (_) {
                      if (controller.modelList.isEmpty) {
                        return TextField(
                          controller: controller.modelCtl,
                          decoration: _filledDecoration(
                            colorScheme,
                            labelText: tr(
                              'pages.setting.ai_setting.view.labeltext_cb2f1709',
                            ),
                            hintText: 'gpt-5.4',
                            prefixIcon: const Icon(Icons.smart_toy),
                          ),
                          onChanged: controller.saveModel,
                        );
                      }
                      return _buildModelSelector(context, controller, theme);
                    },
                  ),
                  const SizedBox(height: 12),
                  SignalBuilder(
                    builder: (_) => _buildReasoningEffortItem(
                      context,
                      controller,
                      colorScheme,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // 模板管理
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        tr('pages.setting.ai_setting.view.text_99711af0'),
                        style: theme.textTheme.titleMedium,
                      ),
                      const Spacer(),
                      TextButton.icon(
                        icon: const Icon(Icons.restore, size: 18),
                        label: Text(
                          tr('pages.setting.ai_setting.view.text_ba2e93e7'),
                        ),
                        onPressed: () =>
                            _confirmRestoreDefaults(context, controller),
                      ),
                      const SizedBox(width: 4),
                      FilledButton.tonalIcon(
                        icon: const Icon(Icons.add, size: 18),
                        label: Text(
                          tr('pages.setting.ai_setting.view.text_7a8a11ea'),
                        ),
                        onPressed: () =>
                            _showTemplateDialog(context, controller),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SignalBuilder(
                    builder: (_) {
                      if (controller.templates.isEmpty) {
                        return Padding(
                          padding: const EdgeInsets.all(16),
                          child: Center(
                            child: Text(
                              tr('pages.setting.ai_setting.view.text_5782fdb7'),
                              style: TextStyle(color: colorScheme.outline),
                            ),
                          ),
                        );
                      }
                      return ReorderableListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        // 自备拖拽把柄，避免桌面端再叠一个默认把柄
                        buildDefaultDragHandles: false,
                        itemCount: controller.templates.length,
                        onReorderItem: controller.reorderTemplate,
                        itemBuilder: (context, index) {
                          final t = controller.templates[index];
                          return Padding(
                            key: ValueKey('${t.name}_$index'),
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Dismissible(
                              key: ValueKey('dismiss_${t.name}_$index'),
                              direction: DismissDirection.endToStart,
                              background: Container(
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(right: 20),
                                decoration: BoxDecoration(
                                  color: colorScheme.errorContainer,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  Icons.delete_outline,
                                  color: colorScheme.onErrorContainer,
                                ),
                              ),
                              confirmDismiss: (_) =>
                                  _confirmDeleteTemplate(context, t.name),
                              onDismissed: (_) =>
                                  controller.deleteTemplate(index),
                              child: Material(
                                color: colorScheme.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(12),
                                clipBehavior: Clip.antiAlias,
                                child: InkWell(
                                  // 点击整行进编辑；删除收进左滑与编辑弹窗
                                  onTap: () => _showTemplateDialog(
                                    context,
                                    controller,
                                    index: index,
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      16,
                                      10,
                                      4,
                                      10,
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                t.name,
                                                style:
                                                    theme.textTheme.titleSmall,
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                t.prompt,
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: theme.textTheme.bodySmall
                                                    ?.copyWith(
                                                      color:
                                                          colorScheme.outline,
                                                    ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        // 48dp 防误触热区，只有把柄能拖动排序
                                        ReorderableDragStartListener(
                                          index: index,
                                          child: SizedBox(
                                            width: 48,
                                            height: 48,
                                            child: Icon(
                                              Icons.drag_handle,
                                              size: 20,
                                              color: colorScheme.outline,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // 交互与显示
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('pages.setting.ai_setting.view.text_e82b6052'),
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  SignalBuilder(
                    builder: (_) => SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        tr('pages.setting.ai_setting.view.text_9e69a1ae'),
                      ),
                      subtitle: Text(
                        tr('pages.setting.ai_setting.view.text_5105b743'),
                      ),
                      value: !controller.aiAutoScroll.value,
                      onChanged: (value) => controller.saveAiAutoScroll(!value),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Info card
          Card(
            color: colorScheme.surfaceContainerHighest,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: colorScheme.primary,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        tr('pages.setting.ai_setting.view.text_cb4ba40b'),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    tr('pages.setting.ai_setting.view.text_40aaec0f'),
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 100),
        ],
      ),
    );
  }

  Future<void> _showProfileName(
    BuildContext context,
    AiSettingController controller, {
    String? currentName,
  }) async {
    var name = currentName ?? '';
    final result = await showAppDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          currentName == null
              ? tr('pages.setting.ai_setting.view.text_225d14b4')
              : tr('pages.setting.ai_setting.view.text_792e721a'),
        ),
        content: TextFormField(
          initialValue: name,
          autofocus: true,
          decoration: InputDecoration(
            labelText: tr('pages.setting.ai_setting.view.labeltext_9919db86'),
          ),
          onChanged: (value) => name = value,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr('pages.setting.ai_setting.view.text_2cd0f3be')),
          ),
          TextButton(
            onPressed: () {
              final trimmed = name.trim();
              if (trimmed.isNotEmpty) Navigator.pop(context, trimmed);
            },
            child: Text(tr('pages.setting.ai_setting.view.text_a3030bf8')),
          ),
        ],
      ),
    );
    if (!context.mounted || result == null) return;
    if (currentName == null) {
      controller.addProfile(result);
    } else {
      controller.renameProfile(result);
    }
  }

  // 模型选择
  /// M3 exposed dropdown 触发器：点击弹出可搜索、虚拟化渲染的模型选择器
  /// （桌面/宽屏用居中 Dialog，移动端窄屏用 ModalBottomSheet），
  /// 避免几百上千个模型时全量构建 PopupMenu 导致卡顿
  Widget _buildModelSelector(
    BuildContext context,
    AiSettingController controller,
    ThemeData theme,
  ) {
    final colorScheme = theme.colorScheme;
    final model = controller.model.value;
    const radius = BorderRadius.vertical(top: Radius.circular(4));
    return Material(
      color: colorScheme.surfaceContainerHighest,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () async {
          final selected = await showSearchablePicker<String>(
            context: context,
            title: tr('pages.article.listen.settings_view.text_1afed6a8'),
            items: [
              for (final item in controller.modelList)
                SearchablePickerItem(value: item, label: item),
            ],
            selectedValue: model.isEmpty ? null : model,
            searchHint: tr('sync.modelSearch'),
            emptyText: tr('sync.modelEmpty'),
            customValueParser: (query) => query,
            customValueLabelBuilder: (query) => tr('sync.modelCustom', [query]),
          );
          if (selected != null) {
            controller.saveModel(selected);
          }
        },
        child: SizedBox(
          height: 56,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Icon(Icons.smart_toy, color: colorScheme.onSurfaceVariant),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    model.isEmpty
                        ? tr('pages.setting.ai_setting.view.text_621e846d')
                        : model,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: model.isEmpty
                          ? colorScheme.onSurfaceVariant
                          : colorScheme.onSurface,
                    ),
                  ),
                ),
                Icon(
                  Icons.arrow_drop_down,
                  color: colorScheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // 思考强度
  Widget _buildReasoningEffortItem(
    BuildContext context,
    AiSettingController controller,
    ColorScheme colorScheme,
  ) {
    return Material(
      color: colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: () => _showReasoningEffortSheet(context, controller),
        leading: Icon(
          Icons.lightbulb_outline_rounded,
          color: colorScheme.primary,
        ),
        title: Text(tr('pages.setting.ai_setting.view.text_9c41b3a9')),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: colorScheme.outline.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                AiSettingController.reasoningEffortLabel(
                  controller.reasoningEffort.value,
                ),
                style: TextStyle(fontSize: 12, color: colorScheme.outline),
              ),
            ),
            const SizedBox(width: 2),
            Icon(Icons.chevron_right, size: 18, color: colorScheme.outline),
          ],
        ),
      ),
    );
  }

  void _showReasoningEffortSheet(
    BuildContext context,
    AiSettingController controller,
  ) {
    showAppSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      clipBehavior: Clip.hardEdge,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (context) => _ReasoningEffortSheet(controller: controller),
    );
  }

  Future<bool?> _confirmDeleteTemplate(BuildContext context, String name) {
    return showAppDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('pages.setting.ai_setting.view.text_f5a3ec56')),
        content: Text(
          tr('pages.setting.ai_setting.view.text_17cc5f1d', [name]),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              tr('pages.setting.ai_setting.view.text_2cd0f3be'),
              style: TextStyle(color: ColorScheme.of(context).outline),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              tr('pages.setting.ai_setting.view.text_2f9daa82'),
              style: TextStyle(color: ColorScheme.of(context).error),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmRestoreDefaults(
    BuildContext context,
    AiSettingController controller,
  ) {
    showAppDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('pages.setting.ai_setting.view.text_b19acac7')),
        content: Text(tr('pages.setting.ai_setting.view.text_b3db196e')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              tr('pages.setting.ai_setting.view.text_2cd0f3be'),
              style: TextStyle(color: ColorScheme.of(context).outline),
            ),
          ),
          TextButton(
            onPressed: () {
              controller.restoreDefaults();
              Navigator.pop(context);
            },
            child: Text(tr('pages.setting.ai_setting.view.text_fac2a67a')),
          ),
        ],
      ),
    );
  }

  void _showTemplateDialog(
    BuildContext context,
    AiSettingController controller, {
    int? index,
  }) {
    final isEdit = index != null;
    final existing = isEdit ? controller.templates[index] : null;
    final nameCtl = TextEditingController(text: existing?.name ?? '');
    final promptCtl = TextEditingController(text: existing?.prompt ?? '');

    showAppDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          isEdit
              ? tr('pages.setting.ai_setting.view.text_83c842e6')
              : tr('pages.setting.ai_setting.view.text_e7dbd572'),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtl,
              decoration: _filledDecoration(
                ColorScheme.of(context),
                labelText: tr(
                  'pages.setting.ai_setting.view.labeltext_f7816a35',
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: promptCtl,
              maxLines: 5,
              decoration: _filledDecoration(
                ColorScheme.of(context),
                labelText: tr(
                  'pages.setting.ai_setting.view.labeltext_cc1ab53a',
                ),
                alignLabelWithHint: true,
              ),
            ),
          ],
        ),
        actions: [
          // 破坏性操作靠左，与确认操作拉开距离
          if (isEdit)
            TextButton(
              onPressed: () async {
                if (await _confirmDeleteTemplate(context, existing!.name) !=
                        true ||
                    !context.mounted) {
                  return;
                }
                controller.deleteTemplate(index);
                Navigator.pop(context);
              },
              child: Text(
                tr('pages.setting.ai_setting.view.text_2f9daa82'),
                style: TextStyle(color: ColorScheme.of(context).error),
              ),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              tr('pages.setting.ai_setting.view.text_2cd0f3be'),
              style: TextStyle(color: ColorScheme.of(context).outline),
            ),
          ),
          TextButton(
            onPressed: () {
              final name = nameCtl.text.trim();
              final prompt = promptCtl.text.trim();
              if (name.isEmpty || prompt.isEmpty) return;
              if (isEdit) {
                controller.updateTemplate(index, name, prompt);
              } else {
                controller.addTemplate(name, prompt);
              }
              Navigator.pop(context);
            },
            child: Text(tr('pages.setting.ai_setting.view.text_fac2a67a')),
          ),
        ],
      ),
    );
  }
}

class _ApiKeyField extends StatefulWidget {
  const _ApiKeyField({super.key, required this.controller});
  final AiSettingController controller;

  @override
  State<_ApiKeyField> createState() => _ApiKeyFieldState();
}

class _ApiKeyFieldState extends State<_ApiKeyField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: widget.controller.apiKeyCtl,
      decoration: _filledDecoration(
        Theme.of(context).colorScheme,
        labelText: 'API Key',
        hintText: 'sk-...',
        prefixIcon: const Icon(Icons.key),
        suffixIcon: IconButton(
          icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility),
          tooltip: _obscure
              ? tr('pages.setting.ai_setting.view.tooltip_4e1449e7')
              : tr('pages.setting.ai_setting.view.tooltip_145219e7'),
          onPressed: () => setState(() => _obscure = !_obscure),
        ),
      ),
      obscureText: _obscure,
      autocorrect: false,
      enableSuggestions: false,
      onChanged: widget.controller.saveApiKey,
    );
  }
}

/// 思考强度滑块
class _ReasoningEffortSheet extends StatefulWidget {
  const _ReasoningEffortSheet({required this.controller});

  final AiSettingController controller;

  @override
  State<_ReasoningEffortSheet> createState() => _ReasoningEffortSheetState();
}

class _ReasoningEffortSheetState extends State<_ReasoningEffortSheet> {
  static const _options = AiSettingController.reasoningEffortOptions;

  late double _value = AiSettingController.reasoningEffortIndexOf(
    widget.controller.reasoningEffort.value,
  ).toDouble();

  int get _index => _value.round();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        4,
        24,
        24 + MediaQuery.viewPaddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            tr('pages.setting.ai_setting.view.text_c4cab18f'),
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(
            tr('pages.setting.ai_setting.view.text_bee688d9'),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.outline,
            ),
          ),
          const SizedBox(height: 20),
          Icon(
            Icons.lightbulb_outline_rounded,
            size: 32,
            color: colorScheme.primary,
          ),
          const SizedBox(height: 8),
          Text(
            AiSettingController.reasoningEffortLabel(_options[_index]),
            style: theme.textTheme.titleMedium,
          ),
          SettingsSlider(
            value: _value,
            max: (_options.length - 1).toDouble(),
            divisions: _options.length - 1,
            formatValue: (v) =>
                AiSettingController.reasoningEffortLabel(_options[v.round()]),
            onPreview: (value) => setState(() => _value = value),
            onCommit: (value) =>
                widget.controller.saveReasoningEffort(_options[value.round()]),
          ),
          Row(
            children: [
              for (final option in _options)
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      AiSettingController.reasoningEffortLabel(option),
                      style: TextStyle(
                        fontSize: 11,
                        color: colorScheme.outline,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CodexAccount extends StatefulWidget {
  const _CodexAccount({required this.controller});
  final AiSettingController controller;

  @override
  State<_CodexAccount> createState() => _CodexAccountState();
}

class _CodexAccountState extends State<_CodexAccount> {
  late Future<bool> signedIn = Codex.instance.signedIn();

  Future<void> _login() async {
    final ok = await showAppDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _CodexLogin(),
    );
    if (!mounted) return;
    setState(() => signedIn = Codex.instance.signedIn());
    if (ok == true) widget.controller.fetchModels();
  }

  Future<void> _logout() async {
    try {
      await Codex.instance.logout();
      if (mounted) setState(() => signedIn = Codex.instance.signedIn());
    } catch (_) {
      SmartDialog.showToast(tr('codex.clearFailed'));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) return Text(tr('codex.appOnly'));
    return FutureBuilder<bool>(
      future: signedIn,
      builder: (context, state) {
        if (state.hasError) return Text(tr('codex.storageFailed'));
        if (!state.hasData) return const LinearProgressIndicator();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(state.data! ? tr('codex.connected') : tr('codex.disclosure')),
            Wrap(
              children: [
                TextButton(
                  onPressed: _login,
                  child: Text(
                    state.data! ? tr('codex.again') : tr('codex.signIn'),
                  ),
                ),
                if (state.data!)
                  TextButton(
                    onPressed: _logout,
                    child: Text(tr('codex.signOut')),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _CodexLogin extends StatefulWidget {
  const _CodexLogin();
  @override
  State<_CodexLogin> createState() => _CodexLoginState();
}

class _CodexLoginState extends State<_CodexLogin> {
  final cancel = CancelToken();
  String? code;
  String? error;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    try {
      await Codex.instance.login(cancel, (value) {
        if (mounted) setState(() => code = value);
      });
      if (mounted && !cancel.isCancelled) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted || cancel.isCancelled) return;
      setState(
        () => error = e is DioException
            ? 'Codex 授权失败，请检查网络及账号的设备码登录设置。'
            : tr('codex.failed'),
      );
    }
  }

  @override
  void dispose() {
    cancel.cancel();
    super.dispose();
  }

  Future<void> _open() async {
    try {
      if (await launchUrl(
        Uri.https('auth.openai.com', '/codex/device'),
        mode: LaunchMode.externalApplication,
      )) {
        return;
      }
    } catch (_) {}
    SmartDialog.showToast(tr('codex.manual'));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(tr('codex.title')),
    scrollable: true,
    content: error != null
        ? Text(error!)
        : code == null
        ? const LinearProgressIndicator()
        : Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(tr('codex.instructions')),
              const SelectableText('https://auth.openai.com/codex/device'),
              const SizedBox(height: 12),
              SelectableText(
                code!,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              Text(tr('codex.wait')),
            ],
          ),
    actions: [
      TextButton(
        onPressed: () {
          cancel.cancel();
          Navigator.pop(context);
        },
        child: Text(error == null ? tr('codex.cancel') : tr('codex.close')),
      ),
      if (code != null && error == null)
        FilledButton(onPressed: _open, child: Text(tr('codex.browser'))),
    ],
  );
}
