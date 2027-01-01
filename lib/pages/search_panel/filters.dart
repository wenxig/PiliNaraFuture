import 'dart:math' show min;

import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/search_text.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/enum_with_label.dart';
import 'package:pilinarafuture/models/common/search/article_search_type.dart';
import 'package:pilinarafuture/models/common/search/user_search_type.dart';
import 'package:pilinarafuture/models/common/search/video_search_type.dart';
import 'package:pilinarafuture/pages/search_panel/article/controller.dart';
import 'package:pilinarafuture/pages/search_panel/controller.dart';
import 'package:pilinarafuture/pages/search_panel/keyword_editor.dart';
import 'package:pilinarafuture/pages/search_panel/user/controller.dart';
import 'package:pilinarafuture/pages/search_panel/video/controller.dart';
import 'package:pilinarafuture/utils/date_utils.dart';

Future<void> showSearchFilters(
  BuildContext context,
  SearchFiltersController model,
) => showAppSheet<void>(
  context: context,
  useSafeArea: true,
  isScrollControlled: true,
  constraints: BoxConstraints(
    maxWidth: min(640, MediaQuery.sizeOf(context).shortestSide),
  ),
  builder: (_) => _Filters(model),
);

class _Filters extends StatefulWidget {
  const _Filters(this.model);
  final SearchFiltersController model;
  @override
  State<_Filters> createState() => _FiltersState();
}

class _FiltersState extends State<_Filters> {
  SearchFiltersController get model => widget.model;

  Widget choices<E extends EnumWithLabel>(
    String title,
    List<E> values,
    E? selected,
    ValueChanged<E> onSelect, {
    bool announce = true,
  }) {
    final colors = ColorScheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 20),
        Text(tr(title), style: const TextStyle(fontSize: 16)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final option in values)
              Semantics(
                selected: selected == option,
                child: SearchText(
                  text: option.label,
                  onTap: (_) {
                    if (model.disposed || !dismissRoute(context)) return;
                    onSelect(option);
                    if (announce) {
                      SmartDialog.showToast(
                        tr('pages.search_panel.controller.showtoast_97aaea86', [
                          option.label,
                        ]),
                      );
                    }
                    model.onReload();
                  },
                  bgColor: selected == option
                      ? colors.secondaryContainer
                      : null,
                  textColor: selected == option
                      ? colors.onSecondaryContainer
                      : null,
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _date(SearchVideoController video, {required bool first}) {
    final colors = ColorScheme.of(context);
    final selected =
        video.pubTimeType == null &&
        (first ? video.customPubBeginDate : video.customPubEndDate);
    final value = first ? video.pubBeginDate : video.pubEndDate;
    return Expanded(
      child: SearchText(
        text: DateFormatUtils.longFormat.format(value),
        textAlign: TextAlign.center,
        bgColor: selected
            ? colors.secondaryContainer
            : colors.outline.withValues(alpha: .1),
        textColor: selected
            ? colors.onSecondaryContainer
            : colors.outline.withValues(alpha: .8),
        onTap: (_) async {
          final date = await showDatePicker(
            context: context,
            initialDate: value,
            firstDate: first ? DateTime(2009, 6, 26) : video.pubBeginDate,
            lastDate: first ? video.pubEndDate : DateTime.now(),
          );
          if (!mounted || date == null || video.disposed) return;
          setState(() => video.selectDate(date, first: first));
          video.onReload();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        16,
        10,
        16,
        100 + MediaQuery.viewPaddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (model case final SearchVideoController video) ...[
            choices(
              'pages.search_panel.video.controller.text_e8ff4d33',
              VideoPubTimeType.values,
              video.pubTimeType,
              video.selectPeriod,
              announce: false,
            ),
            const SizedBox(height: 10),
            Row(
              spacing: 8,
              children: [
                _date(video, first: true),
                Text(tr('pages.search_panel.video.controller.text_65edbf9f')),
                _date(video, first: false),
              ],
            ),
            choices(
              'pages.search_panel.video.controller.text_541b7c68',
              VideoDurationType.values,
              video.videoDurationType,
              (value) => video.videoDurationType = value,
            ),
            choices(
              'pages.search_panel.video.controller.text_c61e3c70',
              VideoZoneType.values,
              video.videoZoneType,
              (value) => video.videoZoneType = value,
            ),
          ] else if (model case final SearchArticleController article) ...[
            choices(
              'pages.search_panel.article.controller.text_a96c9a85',
              ArticleOrderType.values,
              article.articleOrderType.value ?? ArticleOrderType.totalrank,
              (value) => article.articleOrderType.value = value,
            ),
            choices(
              'pages.search_panel.article.controller.text_5d6f637d',
              ArticleZoneType.values,
              article.articleZoneType.value,
              (value) => article.articleZoneType.value = value,
            ),
          ] else if (model case final SearchUserController user) ...[
            choices(
              'pages.search_panel.user.controller.text_008281ce',
              UserOrderType.values,
              user.userOrderType.value,
              (value) => user.userOrderType.value = value,
            ),
            choices(
              'pages.search_panel.user.controller.text_82fa1455',
              UserType.values,
              user.userType.value,
              (value) => user.userType.value = value,
            ),
          ],
          SearchKeywordEditor(model),
        ],
      ),
    );
  }
}
