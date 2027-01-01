import 'dart:math' show max;

import 'package:chat_bottom_container/chat_bottom_container.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/publish_panel_type.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/settings/visuals.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/extension/chat_bottom_panel_ext.dart';

abstract class CommonPublishPage<T> extends StatefulWidget {
  const CommonPublishPage({
    super.key,
    this.initialValue,
    this.imageLengthLimit = 9,
    this.onSave,
    this.autofocus = true,
    this.panelType = .none,
  });

  final String? initialValue;
  final int imageLengthLimit;
  final ValueChanged<T>? onSave;
  final bool autofocus;
  final PanelType panelType;
}

abstract class CommonPublishPageState<T extends CommonPublishPage>
    extends State<T>
    with WidgetsBindingObserver {
  int get openingAuthor => activeAccounts.mainRevision.value;
  late final int _author;
  bool get ownsEditor =>
      mounted && activeAccounts.mainRevision.value == _author;
  bool confirmAuthor() {
    if (ownsEditor) return true;
    if (mounted) SmartDialog.showToast(tr('publish.accountChanged'));
    return false;
  }

  late bool _paused = false;
  late final FocusNode focusNode;
  late final ChatBottomPanelContainerController<PanelType> controller;
  TextEditingController get editController;

  late final Signal<PanelType> panelType;
  late final Signal<bool> enablePublish = signal(false);

  final _publishing = signal(false);
  bool get canSubmit => enablePublish.value && !_publishing.value;
  bool get submitting => _publishing.value;
  Animation<double>? _entrance;

  bool hasPub = false;
  void initPubState();

  bool get handleKeyboard => PlatformUtils.isAndroid && widget.autofocus;

  late ThemeData theme;

  @override
  void initState() {
    super.initState();
    _author = openingAuthor;
    final panelType = widget.panelType;
    this.panelType = Signal(panelType);
    controller = ChatBottomPanelContainerController<PanelType>(
      data: panelType,
      uiScale: prefs.uiScale,
      currentPanelType: panelType == .none ? .none : .other,
    );

    focusNode = FocusNode();

    if (handleKeyboard) {
      WidgetsBinding.instance.addObserver(this);
    }

    initPubState();

    if (widget.autofocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _afterMount());
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    initTheme();
  }

  void initTheme() {
    theme = Theme.of(context);
  }

  @override
  void dispose() {
    _stopWaiting();
    if (!hasPub && ownsEditor) {
      onSave();
    }
    focusNode.dispose();
    editController.dispose();
    if (handleKeyboard) {
      WidgetsBinding.instance.removeObserver(this);
    }
    super.dispose();
  }

  void _afterMount() {
    if (!mounted) return;
    final animation = ModalRoute.of(context)?.animation;
    if (animation == null || animation.isCompleted) {
      _focusIfCurrent();
    } else if (animation.status == AnimationStatus.forward) {
      _entrance = animation..addStatusListener(_onEntrance);
    }
  }

  void _focusIfCurrent() {
    if (!mounted || _paused || ModalRoute.isCurrentOf(context) == false) return;
    if (panelType.peek() == PanelType.none ||
        panelType.peek() == PanelType.keyboard) {
      focusNode.requestFocus();
    }
  }

  void _onEntrance(AnimationStatus status) {
    if (status == AnimationStatus.forward) return;
    _stopWaiting();
    if (status == AnimationStatus.completed) _focusIfCurrent();
  }

  void _stopWaiting() {
    _entrance?.removeStatusListener(_onEntrance);
    _entrance = null;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == .resumed) {
      if (_paused) {
        _paused = false;
        controller.restoreChatPanel();
        final panelType = this.panelType.value;
        if (panelType == .keyboard || panelType == .none) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            if (focusNode.hasFocus) focusNode.unfocus();
            _focusIfCurrent();
          });
        }
      }
    } else if (state == .paused) {
      _paused = true;
      controller.keepChatPanel();
      if (focusNode.hasFocus) {
        focusNode.unfocus();
      }
    }
  }

  void updatePanelType(PanelType type) {
    controller.updatePanelType(
      type == .keyboard ? .keyboard : .other,
      data: type,
    );
  }

  void hidePanel([_]) {
    if (focusNode.hasFocus) focusNode.unfocus();
    if (ChatBottomPanelType.none == controller.currentPanelType) return;
    controller.updatePanelType(ChatBottomPanelType.none);
  }

  Widget buildEmojiPickerPanel() {
    double height = (MediaQuery.sizeOf(context).shortestSide >= 600)
        ? 300
        : 170;
    final keyboardHeight = controller.keyboardHeight;
    if (keyboardHeight != 0) {
      height = max(height, keyboardHeight);
    }
    return SizedBox(
      height: height,
      child: customPanel,
    );
  }

  Widget buildMorePanel() => throw UnimplementedError();

  Widget _buildPanel(PanelType? type) {
    if (type == null) return const SizedBox.shrink();
    switch (type) {
      case .emoji:
        return buildEmojiPickerPanel();
      case .more:
        return buildMorePanel();
      default:
        return const SizedBox.shrink();
    }
  }

  void _onPanelTypeChange(ChatBottomPanelType panelType, PanelType? data) {
    switch (panelType) {
      case .none:
        this.panelType.value = .none;
      case .keyboard:
        this.panelType.value = .keyboard;
      case .other:
        if (data == null) return;
        this.panelType.value = data;
    }
  }

  Widget buildPanelContainer([Color? panelBgColor]) {
    return ChatBottomPanelContainer<PanelType>(
      controller: controller,
      inputFocusNode: focusNode,
      otherPanelWidget: _buildPanel,
      onPanelTypeChange: _onPanelTypeChange,
      panelBgColor: panelBgColor ?? theme.colorScheme.surface,
    );
  }

  void onSubmitted(String value) {
    if (canSubmit) submit();
  }

  Future<void> submit() => publishOnce(onPublish);

  Future<void> publishOnce(Future<void> Function() task) async {
    if (hasPub || _publishing.peek() || !confirmAuthor()) return;
    _publishing.value = true;
    try {
      await task();
    } finally {
      _publishing.value = false;
    }
  }

  Future<void> onPublish();

  Future<void> onCustomPublish({List<Map<String, dynamic>>? pictures});

  Widget? get customPanel => null;

  void onChanged(String value) {
    enablePublish.value = value.trim().isNotEmpty;
  }

  void onSave();
}
