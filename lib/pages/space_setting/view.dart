import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/loading_widget/loading_widget.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/people/application/privacy.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/space_setting/privacy.dart';
import 'package:pilinarafuture/pages/space_setting/controller.dart';
import 'package:pilinarafuture/presentation/load_view.dart';
import 'package:pilinarafuture/runtime/view_model.dart';

class SpaceSettingPage extends StatefulWidget {
  const SpaceSettingPage({super.key});

  @override
  State<SpaceSettingPage> createState() => _SpaceSettingPageState();
}

class _SpaceSettingPageState extends State<SpaceSettingPage> with ModelOwner {
  late final _controller = own(SpaceSettingController());

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SimpleScaffold(
      appBar: AppBar(title: Text(tr('pages.space_setting.view.text_731c8e5a'))),
      body: LoadView(
        source: _controller.loadingState,
        builder: (_, state) => _buildBody(theme, state),
      ),
    );
  }

  Widget _buildBody(
    ThemeData theme,
    LoadingState<SpacePrivacyDraft?> loadingState,
  ) {
    return switch (loadingState) {
      Loading() => const SizedBox.shrink(),
      Success<SpacePrivacyDraft?>(:final response) =>
        response == null
            ? scrollErrorWidget(onReload: _controller.onReload)
            : Builder(
                builder: (context) {
                  final padding = MediaQuery.viewPaddingOf(context);
                  final divider = Divider(
                    height: 1,
                    indent: max(16, padding.left),
                    color: theme.colorScheme.outline.withValues(alpha: 0.1),
                  );
                  final dividerL = SliverToBoxAdapter(
                    child: Divider(
                      height: 12,
                      thickness: 12,
                      color: theme.colorScheme.outline.withValues(alpha: 0.1),
                    ),
                  );
                  return CustomScrollView(
                    slivers: [
                      for (final section in response.privacy.sections) ...[
                        dividerL,
                        SliverList.separated(
                          itemCount: section.length,
                          itemBuilder: (_, index) =>
                              _item(response, section[index]),
                          separatorBuilder: (_, _) => divider,
                        ),
                      ],
                      dividerL,
                      SliverToBoxAdapter(
                        child: SizedBox(height: padding.bottom + 100),
                      ),
                    ],
                  );
                },
              ),
      Failure(:final errMsg) => scrollErrorWidget(
        errMsg: errMsg,
        onReload: _controller.onReload,
      ),
    };
  }

  Widget _item(SpacePrivacyDraft draft, SpaceSettingModel item) {
    return StatefulBuilder(
      key: ObjectKey(item),
      builder: (context, update) {
        final visible = draft.visible(item);
        void onChanged([bool? value]) =>
            update(() => draft.change(item, value ?? !visible));

        return ListTile(
          dense: true,
          onTap: onChanged,
          title: Text(item.name, style: const TextStyle(fontSize: 14)),
          trailing: Transform.scale(
            alignment: Alignment.centerRight,
            scale: 0.8,
            child: Switch(value: visible, onChanged: onChanged),
          ),
        );
      },
    );
  }
}
