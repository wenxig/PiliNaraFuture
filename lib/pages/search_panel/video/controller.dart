import 'dart:math';

import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show Mode;
import 'package:pilinarafuture/grpc/reply.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/search/video_search_type.dart';
import 'package:pilinarafuture/models/search/result.dart';
import 'package:pilinarafuture/models/video_reply_preview.dart';
import 'package:pilinarafuture/pages/search/widgets/search_text.dart';
import 'package:pilinarafuture/pages/search_panel/controller.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/date_utils.dart';
import 'package:pilinarafuture/utils/id_utils.dart';
import 'package:pilinarafuture/utils/recommend_filter.dart';
import 'package:pilinarafuture/utils/url_utils.dart';

final _b23Regex = RegExp(r'b23\.tv/[A-Za-z0-9]{7}$', caseSensitive: false);

mixin SearchVideoMixin on SearchVideoController {
  late bool _hasJump2Video = false;

  @override
  void initialize() {
    super.initialize();
    _jump2Video();
  }

  @override
  bool customHandleResponse(bool isRefresh, Success<SearchVideoData> response) {
    if (isRefresh && !_hasJump2Video) {
      _hasJump2Video = true;
      _onPushDetail(response.response.list);
    }
    return super.customHandleResponse(isRefresh, response);
  }

  void _onPushDetail(List<SearchVideoItemModel>? resultList) {
    try {
      final aid = int.tryParse(keyword);
      if (aid != null && resultList?.firstOrNull?.aid == aid) {
        nav.links.video(aid, null, showDialog: false);
      }
    } catch (_) {}
  }

  Future<void> _jump2Video() async {
    if (IdUtils.avRegexExact.hasMatch(keyword)) {
      final aid = int.tryParse(keyword.substring(2));
      if (aid == null || aid <= 0) return;
      _hasJump2Video = true;
      nav.links.video(
        aid,
        null,
        showDialog: false,
      );
    } else if (IdUtils.bvRegexExact.hasMatch(keyword)) {
      _hasJump2Video = true;
      nav.links.video(null, keyword, showDialog: false);
    } else if (_b23Regex.hasMatch(keyword)) {
      _hasJump2Video = true;
      final redirectUrl = await UrlUtils.parseRedirectUrl(keyword);
      if (!disposed && redirectUrl != null) {
        final matchRes = IdUtils.matchAvorBv(input: redirectUrl);
        final aid = matchRes.av;
        String? bvid = matchRes.bv;
        if (aid != null || bvid != null) {
          bvid ??= IdUtils.av2bv(aid!);
          nav.links.video(aid, bvid, showDialog: false);
        }
      }
    }
  }
}

class SearchVideoController
    extends SearchPanelController<SearchVideoData, SearchVideoItemModel> {
  SearchVideoController({
    required super.session,
    required super.searchType,
  });

  @override
  void initialize() {
    super.initialize();
    videoDurationType = .all;
    videoZoneType = .all;
    DateTime now = DateTime.now();
    pubBeginDate = DateTime(now.year, now.month, 1, 0, 0, 0);
    pubEndDate = DateTime(now.year, now.month, now.day, 23, 59, 59);
  }

  @override
  List<SearchVideoItemModel>? getDataList(SearchVideoData response) {
    return response.list;
  }

  @override
  bool customHandleResponse(bool isRefresh, Success<SearchVideoData> response) {
    final list = response.response.list;
    if (list != null) {
      list.removeWhere(
        (item) =>
            RecommendFilter.searchShouldRemove(item.owner.mid, item.title),
      );
    }
    return super.customHandleResponse(isRefresh, response);
  }

  final _previews = <int, Future<VideoReplyPreview?>>{};

  Future<VideoReplyPreview?> previewFor(int aid) =>
      _previews.putIfAbsent(aid, () async {
        try {
          final result = await ReplyGrpc.mainList(
            type: 1,
            oid: aid,
            mode: Mode.MAIN_LIST_HOT,
            skipEmptyPages: false,
            offset: null,
          );
          final data = result.dataOrNull;
          if (data == null) return null;
          for (final reply in data.replies) {
            final text = reply.content.message.trim();
            if (text.isNotEmpty && reply.id.toInt() > 0) {
              return VideoReplyPreview(
                id: reply.id,
                author: reply.member.name,
                text: text,
              );
            }
          }
        } catch (e) {
          debugPrint('Search reply preview: $e');
        }
        return null;
      });

  final Signal<ArchiveFilterType> selectedType = signal(
    ArchiveFilterType.totalrank,
  );
  VideoPubTimeType? pubTimeType = VideoPubTimeType.all;
  late DateTime pubBeginDate;
  late DateTime pubEndDate;
  bool customPubBeginDate = false;
  bool customPubEndDate = false;

  void onShowFilterDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      constraints: BoxConstraints(
        maxWidth: min(640, MediaQuery.sizeOf(context).shortestSide),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          final theme = Theme.of(context);
          Widget dateWidget([bool isFirst = true]) {
            final enable =
                pubTimeType == null &&
                (isFirst ? customPubBeginDate : customPubEndDate);
            return SearchText(
              text: DateFormatUtils.longFormat.format(
                isFirst ? pubBeginDate : pubEndDate,
              ),
              textAlign: TextAlign.center,
              onTap: (text) {
                showDatePicker(
                  context: context,
                  initialDate: isFirst ? pubBeginDate : pubEndDate,
                  firstDate: isFirst ? DateTime(2009, 6, 26) : pubBeginDate,
                  lastDate: isFirst ? pubEndDate : DateTime.now(),
                ).then((selectedDate) {
                  if (selectedDate != null) {
                    if (isFirst) {
                      customPubBeginDate = true;
                      pubBeginDate = selectedDate;
                    } else {
                      customPubEndDate = true;
                      pubEndDate = selectedDate;
                    }
                    pubTimeType = null;
                    SmartDialog.dismiss();
                    pubBegin =
                        DateTime(
                          pubBeginDate.year,
                          pubBeginDate.month,
                          pubBeginDate.day,
                          0,
                          0,
                          0,
                        ).millisecondsSinceEpoch ~/
                        1000;
                    pubEnd =
                        DateTime(
                          pubEndDate.year,
                          pubEndDate.month,
                          pubEndDate.day,
                          23,
                          59,
                          59,
                        ).millisecondsSinceEpoch ~/
                        1000;
                    setState(() {});
                    onSortSearch();
                  }
                });
              },
              bgColor: enable
                  ? theme.colorScheme.secondaryContainer
                  : theme.colorScheme.outline.withValues(alpha: 0.1),
              textColor: enable
                  ? theme.colorScheme.onSecondaryContainer
                  : theme.colorScheme.outline.withValues(alpha: 0.8),
            );
          }

          return SingleChildScrollView(
            padding: EdgeInsets.only(
              top: 20,
              left: 16,
              right: 16,
              bottom: 100 + MediaQuery.viewPaddingOf(context).bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 10),
                Text(
                  tr('pages.search_panel.video.controller.text_e8ff4d33'),
                  style: const TextStyle(fontSize: 16),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: VideoPubTimeType.values.map((e) {
                    final isCurr = e == pubTimeType;
                    return SearchText(
                      text: e.label,
                      onTap: (text) {
                        pubTimeType = e;
                        DateTime now = DateTime.now();
                        if (e == VideoPubTimeType.all) {
                          pubBegin = null;
                          pubEnd = null;
                        } else {
                          pubBegin =
                              DateTime(
                                now.year,
                                now.month,
                                now.day -
                                    (e == VideoPubTimeType.day
                                        ? 0
                                        : e == VideoPubTimeType.week
                                        ? 6
                                        : 179),
                                0,
                                0,
                                0,
                              ).millisecondsSinceEpoch ~/
                              1000;
                          pubEnd =
                              DateTime(
                                now.year,
                                now.month,
                                now.day,
                                23,
                                59,
                                59,
                              ).millisecondsSinceEpoch ~/
                              1000;
                        }
                        if (finishRoute(context)) onSortSearch();
                      },
                      bgColor: isCurr
                          ? theme.colorScheme.secondaryContainer
                          : null,
                      textColor: isCurr
                          ? theme.colorScheme.onSecondaryContainer
                          : null,
                    );
                  }).toList(),
                ),
                const SizedBox(height: 8),
                Row(
                  spacing: 8,
                  children: [
                    Expanded(child: dateWidget()),
                    Text(
                      tr('pages.search_panel.video.controller.text_65edbf9f'),
                      style: const TextStyle(fontSize: 13),
                    ),
                    Expanded(child: dateWidget(false)),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  tr('pages.search_panel.video.controller.text_541b7c68'),
                  style: const TextStyle(fontSize: 16),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: VideoDurationType.values.map((e) {
                    final isCurr = e == videoDurationType;
                    return SearchText(
                      text: e.label,
                      onTap: (_) {
                        videoDurationType = e;
                        if (finishRoute(context)) onSortSearch(label: e.label);
                      },
                      bgColor: isCurr
                          ? theme.colorScheme.secondaryContainer
                          : null,
                      textColor: isCurr
                          ? theme.colorScheme.onSecondaryContainer
                          : null,
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),
                Text(
                  tr('pages.search_panel.video.controller.text_c61e3c70'),
                  style: const TextStyle(fontSize: 16),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: VideoZoneType.values.map((e) {
                    final isCurr = e == videoZoneType;
                    return SearchText(
                      text: e.label,
                      onTap: (_) {
                        videoZoneType = e;
                        if (finishRoute(context)) onSortSearch(label: e.label);
                      },
                      bgColor: isCurr
                          ? theme.colorScheme.secondaryContainer
                          : null,
                      textColor: isCurr
                          ? theme.colorScheme.onSecondaryContainer
                          : null,
                    );
                  }).toList(),
                ),
                buildKeywordFilterSection(context, theme, setState),
              ],
            ),
          );
        },
      ),
    );
  }
}
