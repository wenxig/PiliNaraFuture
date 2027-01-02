import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:flutter_svg/svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/assets.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/loading_widget.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/search_text.dart';
import 'package:pilinarafuture/design/confirm_dialog.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/design/view_insets.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/messages/data/keywords.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/whisper_block/controller.dart';
import 'package:pilinarafuture/presentation/load_view.dart';
import 'package:pilinarafuture/runtime/view_model.dart';

class WhisperBlockPage extends StatefulWidget {
  const WhisperBlockPage({super.key});

  @override
  State<WhisperBlockPage> createState() => _WhisperBlockPageState();
}

class _WhisperBlockPageState extends State<WhisperBlockPage> with ModelOwner {
  late final _controller = own(WhisperBlockController(MessageKeywords()));

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return SimpleScaffold(
      appBar: AppBar(title: Text(tr('pages.whisper_block.view.text_2d447418'))),
      body: LoadView(
        source: _controller.loadingState,
        builder: (_, state) => _buildBody(theme, state),
      ),
    );
  }

  Widget _buildBody(
    ThemeData theme,
    LoadingState<BlockedKeywords> loadingState,
  ) {
    return switch (loadingState) {
      Loading() => m3eLoading,
      Success(:final response) =>
        response.words.isNotEmpty
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          tr('pages.whisper_block.view.text_a4fb106a'),
                          style: TextStyle(
                            fontSize: 13,
                            color: theme.colorScheme.outline,
                          ),
                        ),
                        if (response.maxCount case final count?)
                          Text(
                            '${response.words.length}/$count',
                            style: TextStyle(
                              fontSize: 13,
                              color: theme.colorScheme.outline,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(12),
                      child: Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: response.words
                            .map(
                              (e) => SearchText(
                                text: e,
                                onTap: (keyword) {
                                  showConfirmDialog(
                                    context: context,
                                    title: Text(
                                      tr(
                                        'pages.whisper_block.view.text_3a759c73',
                                      ),
                                    ),
                                    content: Text(
                                      tr(
                                        'pages.whisper_block.view.text_18e5aa20',
                                      ),
                                    ),
                                    onConfirm: () => _apply(e, block: false),
                                  );
                                },
                              ),
                            )
                            .toList(),
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.only(
                      left: 25,
                      right: 25,
                      bottom: MediaQuery.viewPaddingOf(context).bottom + 10,
                    ),
                    child: FilledButton.tonal(
                      onPressed: () => _onAdd(response),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.add, size: 22),
                          Text(tr('pages.whisper_block.view.text_3f02c260')),
                        ],
                      ),
                    ),
                  ),
                ],
              )
            : Align(
                alignment: const Alignment(0, -0.5),
                child: Column(
                  spacing: 6,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SvgPicture.asset(Assets.error, height: 156),
                    Text(
                      tr('pages.whisper_block.view.text_a62c4f87'),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(tr('pages.whisper_block.view.text_30ae870d')),
                    FilledButton.tonal(
                      onPressed: () => _onAdd(response),
                      style: FilledButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.add, size: 22),
                          Text(tr('pages.whisper_block.view.text_7a8a11ea')),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
      Failure(:final errMsg) => scrollErrorWidget(
        errMsg: errMsg,
        onReload: _controller.onReload,
      ),
    };
  }

  Future<bool> _apply(String keyword, {required bool block}) async {
    final res = await _controller.change(keyword, block: block);
    if (!mounted || res == null) return false;
    if (res.isSuccess) {
      SmartDialog.showToast(
        block
            ? tr('pages.whisper_block.controller.showtoast_ee1a3c93')
            : tr('pages.whisper_block.controller.showtoast_5223f91b'),
      );
      return true;
    }
    res.toast();
    return false;
  }

  void _onAdd(BlockedKeywords rules) {
    if (rules.maxCount case final count?
        when count <= rules.words.length && rules.limitText.isNotEmpty) {
      SmartDialog.showToast(rules.limitText);
      return;
    }
    String keyword = '';
    showAppSheet<void>(
      context: context,
      enableDrag: false,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (context) {
        final theme = Theme.of(context);
        return Padding(
          padding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 12) +
              EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
          child: ViewInsetsSafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      tr('pages.whisper_block.view.text_3f02c260'),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    PressTarget(
                      onTap: () => dismissRoute(context),
                      behavior: HitTestBehavior.opaque,
                      child: Icon(
                        Icons.clear,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  autofocus: true,
                  maxLength: rules.maxLength,
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: tr('pages.whisper_block.view.hinttext_60120ff0'),
                    visualDensity: .standard,
                    hintStyle: const TextStyle(fontSize: 14),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    border: const OutlineInputBorder(
                      borderSide: BorderSide.none,
                      borderRadius: BorderRadius.all(Radius.circular(25)),
                    ),
                    filled: true,
                    fillColor: theme.colorScheme.onInverseSurface,
                  ),
                  onChanged: (value) => keyword = value,
                ),
                const SizedBox(height: 12),
                SignalBuilder(
                  builder: (_) => FilledButton.tonalIcon(
                    onPressed: _controller.adding.value
                        ? null
                        : () async {
                            final input = keyword;
                            if (input.isEmpty) return;
                            final existing =
                                _controller.loadingState
                                    .peek()
                                    .dataOrNull
                                    ?.words
                                    .contains(input) ==
                                true;
                            final done =
                                existing || await _apply(input, block: true);
                            if (context.mounted && done && keyword == input) {
                              dismissRoute(context);
                            }
                          },
                    icon: const Icon(Icons.add, size: 22),
                    label: Text(tr('pages.whisper_block.view.text_3f02c260')),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(40),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
