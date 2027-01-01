import 'dart:async';

import 'package:collection/collection.dart';
import 'package:dio/dio.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

import 'package:pilinarafuture/features/chat/application/message.dart';
import 'package:pilinarafuture/features/chat/application/playback.dart';
import 'package:pilinarafuture/features/chat/application/prompt.dart';
import 'package:pilinarafuture/features/chat/application/response.dart';
import 'package:pilinarafuture/features/chat/application/transcripts.dart';
import 'package:pilinarafuture/features/chat/data/transcripts.dart';
import 'package:pilinarafuture/features/subtitles/application/transcript.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/video/video_detail/page.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/services/ai_chat/ai_chat_service.dart';
import 'package:pilinarafuture/settings/ai_profiles.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/state/signals.dart';

class AiChatController extends ViewModel {
  final messages = ListSignal(<ChatMessage>[]);
  final isRequesting = signal(false);
  final subtitleWarning = signal(false);
  final hasVideoContext = signal(false);
  final selectedProfile = Signal<Map<String, String>?>(null);

  Map<String, String> get currentProfile =>
      selectedProfile.value ?? prefs.aiProfiles.selected;

  /// 多P场景下已载入上下文的分P列表（按分P序号升序，只增不减，重置时清空）。
  final loadedParts = ListSignal(<LoadedPartContext>[]);

  /// 当前正在拉取字幕的分P序号集合，用于上下文条的局部加载态展示。
  final loadingPartPages = SetSignal(<int>{});

  /// 最近一次追加成功的分P序号集合，用于触发新入队胶囊的弹性入场动效。
  final newlyAddedPartPages = SetSignal(<int>{});

  AiChatController(this._playback, {ChatTranscripts? transcripts})
    : _transcripts = transcripts ?? chatTranscripts;
  final ChatTranscripts _transcripts;

  final ChatPlayback _playback;
  late final _parts = computed(() => ChatParts(_playback.details?.pages));
  late final _loadedCids = computed(
    () => {for (final part in loadedParts) part.cid},
  );

  // --- Cached video context for system message injection ---
  String? _cachedVideoContext;
  String? _cachedMultiPartBaseContext;
  int _contextLoadIndex = -1;
  CancelToken? _requestToken;
  ChatMessage? _responseMessage;

  /// 已载入但尚未经过分析/提问消费的分P序号（用于选项A「分析」自动聚焦最新批次）。
  final List<int> _pendingFocusPartPages = [];

  // --- 长文本提示自动收起计时器 ---
  Timer? _subtitleWarningTimer;

  @override
  void release() {
    cancelRequest();
    _hideSubtitleWarning();
    _parts.dispose();
    _loadedCids.dispose();
    super.release();
  }

  void _showSubtitleWarning() {
    _subtitleWarningTimer?.cancel();
    subtitleWarning.value = true;
    _subtitleWarningTimer = Timer(const Duration(seconds: 4), () {
      if (!disposed) subtitleWarning.value = false;
    });
  }

  void _hideSubtitleWarning() {
    _subtitleWarningTimer?.cancel();
    _subtitleWarningTimer = null;
    subtitleWarning.value = false;
  }

  bool get hasSubtitles => _playback.subtitleUrl?.isNotEmpty ?? false;
  List<Part> get videoParts => _parts.value.all;
  bool get isMultiPart => videoParts.length > 1;
  int get currentCid => _playback.cid;
  Part? get currentPart => _parts.value.current(currentCid);
  int partPageOf(Part part, [int? fallbackIndex]) =>
      _parts.value.pageOf(part, fallbackIndex);
  int get currentPartPage => switch (currentPart) {
    final part? => partPageOf(part),
    null => 1,
  };
  int get maxPartPage => _parts.value.maxPage;
  bool isPartLoaded(int? cid) => cid != null && _loadedCids.value.contains(cid);

  Future<ChatJump> jump(int seconds, {int? page}) async {
    if (disposed) return .unavailable;
    return _parts.value.jump(_playback, seconds, page: page);
  }

  bool get isCurrentPartLoaded {
    if (!isMultiPart) return hasVideoContext.value;
    return isPartLoaded(currentCid);
  }

  int get totalLoadedChars =>
      loadedParts.fold<int>(0, (sum, e) => sum + e.charCount);

  String _buildVideoInfo() {
    final details = _playback.details;
    final info = StringBuffer();
    if (details?.title case final title? when title.isNotEmpty) {
      info.writeln('视频标题：$title');
    }
    if (details?.desc case final description? when description.isNotEmpty) {
      info.writeln('视频简介：$description');
    }
    if (info.isNotEmpty) info.writeln();
    return info.toString();
  }

  String _buildMultiPartBaseContext() {
    final sb = StringBuffer(_buildVideoInfo());
    final parts = videoParts;
    if (parts.isNotEmpty) {
      sb.writeln('## 分P目录（共 ${parts.length} 个分P）');
      for (var i = 0; i < parts.length; i++) {
        final p = parts[i];
        final page = partPageOf(p, i);
        final title = partTitle(p, page);
        final dur = partDuration(p.duration);
        sb.writeln(
          dur.isNotEmpty ? '- P$page [$dur] $title' : '- P$page $title',
        );
      }
    }
    return sb.toString().trimRight();
  }

  /// 单P：只载入上下文，不请求 AI；多P：载入当前播放分P。
  Future<void> loadVideoContext() async {
    if (isMultiPart) {
      await loadCurrentPartContext();
      return;
    }
    if (hasVideoContext.value) return;
    await _runRequest(
      loadContext: true,
      errorPrefix: tr('pages.ai_chat.controller.errorprefix_3d3ad6d9'),
    );
  }

  /// 多P快捷入口：一键载入当前正在播放的分P。
  Future<void> loadCurrentPartContext() async {
    final part = currentPart;
    if (part == null) return;
    if (isPartLoaded(part.cid)) return;
    await loadPartsContext([part]);
  }

  /// 多P批量入口：将选中的未载入分P追加进上下文流。
  Future<void> loadPartsContext(List<Part> parts) async {
    if (!isMultiPart) {
      await loadVideoContext();
      return;
    }
    final targets = parts
        .where((p) => p.cid != null && !isPartLoaded(p.cid))
        .toList();
    if (targets.isEmpty) {
      SmartDialog.showToast(tr('sync.partAlready'));
      return;
    }
    await _runRequest(partsToLoad: targets, errorPrefix: '载入失败');
  }

  Future<void> _loadVideoContext(CancelToken token) async {
    final videoInfo = _buildVideoInfo();
    final url = _playback.subtitleUrl;
    final hasSubs = url != null && url.isNotEmpty;
    String? subtitleText;

    if (hasSubs) {
      final processed = await _transcripts.read(url, token);
      if (!_isCurrentRequest(token)) return;
      if (processed == null) {
        SmartDialog.showToast(
          tr('pages.ai_chat.controller.showtoast_684829af'),
        );
        return;
      }
      subtitleText = processed.text;
      if (processed.isTooLong) {
        _showSubtitleWarning();
      } else {
        _hideSubtitleWarning();
      }
    }

    if (!_isCurrentRequest(token)) return;
    _cachedVideoContext = _assembleVideoContext(videoInfo, subtitleText);
    hasVideoContext.value = true;

    _contextLoadIndex = messages.length;
    messages.add(ChatMessage(role: 'system', content: '', isDivider: true));
    if (!hasSubs) {
      messages.add(
        ChatMessage(
          role: 'assistant',
          content: '⚠️ 已载入视频标题与简介。由于未获取到字幕，AI 分析深度可能受限，请提问。',
          isLocalNotice: true,
        ),
      );
    }
  }

  /// 仅合并当前会话中成功加载的分 P。失败的条目保留在选择器中供重试。
  Future<bool> _loadMultiPartContexts(
    List<Part> rawParts,
    CancelToken token, {
    bool showNoSubtitleNotice = true,
  }) async {
    final entries = _parts.value.select(rawParts, _loadedCids.value);
    if (entries.isEmpty) return true;
    final clip = (
      aid: _playback.aid,
      bvid: _playback.bvid,
      cid: currentCid,
      subtitleUrl: _playback.subtitleUrl,
    );
    loadingPartPages.addAll(entries.map((entry) => entry.page));
    try {
      final succeeded = await _transcripts.load(clip, entries, token);
      if (!_isCurrentRequest(token)) return false;
      final failedCount = entries.length - succeeded.length;

      if (succeeded.isEmpty) {
        SmartDialog.showToast(tr('sync.partRetry'));
        return false;
      }

      final isFirstLoad = !hasVideoContext.value;
      if (isFirstLoad) {
        _cachedMultiPartBaseContext = _buildMultiPartBaseContext();
        _contextLoadIndex = messages.length;
        hasVideoContext.value = true;
      }

      final payloadBuf = StringBuffer();
      final merged = [...loadedParts];
      for (final item in succeeded) {
        if (payloadBuf.isNotEmpty) payloadBuf.writeln();
        final dur = partDuration(item.part.duration);
        payloadBuf.writeln(
          dur.isNotEmpty
              ? '### P${item.page}：${item.title}（时长 $dur）'
              : '### P${item.page}：${item.title}',
        );
        if (item.hasSubtitle && item.subtitleText != null) {
          payloadBuf.writeln(item.subtitleText);
        } else {
          payloadBuf.writeln('【警告：当前分P未提供字幕数据】');
        }

        merged.add(
          LoadedPartContext(
            cid: item.part.cid,
            page: item.page,
            title: item.title,
            durationSeconds: item.part.duration,
            hasSubtitle: item.hasSubtitle,
            charCount: item.charCount,
          ),
        );
      }
      loadedParts.value = merged..sort((a, b) => a.page.compareTo(b.page));
      final addedPages = succeeded.map((item) => item.page).toSet();
      final focus = {..._pendingFocusPartPages, ...addedPages};
      _pendingFocusPartPages
        ..clear()
        ..addAll(focus)
        ..sort();
      newlyAddedPartPages.value = addedPages;
      if (totalLoadedChars > Transcript.warningLength) {
        _showSubtitleWarning();
      } else {
        _hideSubtitleWarning();
      }

      final dividerText = _formatMultiPartDivider(
        succeeded,
        isFirstLoad: isFirstLoad,
      );
      messages.add(
        ChatMessage(
          role: 'system',
          content: '',
          isDivider: true,
          dividerText: dividerText,
          contextPayload: payloadBuf.toString().trimRight(),
        ),
      );

      if (failedCount > 0) {
        SmartDialog.showToast(
          tr('sync.partPartial', [succeeded.length, failedCount]),
        );
      } else if (showNoSubtitleNotice &&
          succeeded.length == 1 &&
          !succeeded.first.hasSubtitle) {
        messages.add(
          ChatMessage(
            role: 'assistant',
            content:
                '⚠️ P${succeeded.first.page}《${succeeded.first.title}》未提取到字幕，已仅载入分P标题与视频简介。',
            isLocalNotice: true,
            defaultPartPage: succeeded.first.page,
          ),
        );
      }
      return true;
    } finally {
      if (identical(_requestToken, token)) {
        loadingPartPages.removeAll(entries.map((e) => e.page));
      }
    }
  }

  String _formatMultiPartDivider(
    List<PartTranscript> succeeded, {
    required bool isFirstLoad,
  }) {
    final prefix = isFirstLoad ? '已载入目录及 ' : '已追加 ';
    if (succeeded.length == 1) {
      final item = succeeded.first;
      final suffix = item.hasSubtitle ? '' : tr('sync.partNo');
      return '${prefix}P${item.page}：${item.title}$suffix';
    }
    final labels = succeeded.map((e) => 'P${e.page}').join('、');
    final noSubCount = succeeded.where((e) => !e.hasSubtitle).length;
    final suffix = noSubCount > 0 ? '（含 $noSubCount 个无字幕）' : '';
    return '$prefix$labels（共 ${succeeded.length} 个分P）$suffix';
  }

  /// Assemble the video context string for system message injection (single-part).
  String _assembleVideoContext(String videoInfo, String? subtitleText) {
    final sb = StringBuffer();
    if (videoInfo.isNotEmpty) sb.write(videoInfo);
    if (subtitleText != null && subtitleText.isNotEmpty) {
      sb
        ..writeln('## 字幕内容')
        ..writeln(subtitleText);
    } else {
      sb.writeln('## 字幕内容\n【警告：当前视频未提供字幕数据】');
    }
    return sb.toString();
  }

  /// Start analysis with a template prompt.
  ///
  /// 多P模式下采用选项 A：若当前播放分P尚未载入，先自动补导当前分P再发送模板。
  Future<void> startAnalysis(String templatePrompt, {String? templateName}) {
    if (isMultiPart) {
      final cur = currentPart;
      final needAutoLoad = cur != null && !isPartLoaded(cur.cid);
      return _runRequest(
        prompt: templatePrompt,
        templateName: templateName,
        isTemplateAnalysis: true,
        partsToLoad: needAutoLoad ? [cur] : null,
        errorPrefix: '分析失败',
      );
    }
    return _runRequest(
      prompt: templatePrompt,
      templateName: templateName,
      isTemplateAnalysis: true,
      loadContext: true,
      errorPrefix: '分析失败',
    );
  }

  /// Send a follow-up message.
  Future<void> sendFollowUp(String text) async {
    if (text.trim().isEmpty) return;
    await _runRequest(
      prompt: text.trim(),
      errorPrefix: tr('pages.ai_chat.controller.errorprefix_126fbf59'),
    );
  }

  bool _isCurrentRequest(CancelToken token) =>
      identical(_requestToken, token) && !token.isCancelled && !disposed;

  ({String? apiContent, int? defaultPartPage}) _resolveMultiPartPromptScope(
    String prompt, {
    required bool isTemplateAnalysis,
  }) {
    if (!isMultiPart || !hasVideoContext.value) {
      return (apiContent: null, defaultPartPage: null);
    }

    if (isTemplateAnalysis) {
      final focusPages = _pendingFocusPartPages.isNotEmpty
          ? List<int>.from(_pendingFocusPartPages)
          : (isCurrentPartLoaded ? [currentPartPage] : <int>[]);
      _pendingFocusPartPages.clear();

      if (focusPages.length == 1) {
        final page = focusPages.first;
        final ctx = loadedParts.firstWhereOrNull((e) => e.page == page);
        final label = ctx != null ? 'P$page《${ctx.title}》' : 'P$page';
        return (
          apiContent: '请重点针对 $label 执行以下分析任务（如与此前已载入分P有关联可适当对照）：\n\n$prompt',
          defaultPartPage: page,
        );
      }
      if (focusPages.length > 1) {
        final labels = focusPages.map((p) => 'P$p').join('、');
        return (
          apiContent:
              '请重点针对最新载入的 $labels 执行以下分析任务（如与此前已载入分P有关联可适当对照）：\n\n$prompt',
          defaultPartPage: null,
        );
      }
    } else {
      _pendingFocusPartPages.clear();
    }

    return (
      apiContent: null,
      defaultPartPage: loadedParts.length == 1 ? loadedParts.first.page : null,
    );
  }

  Future<void> _runRequest({
    String? prompt,
    String? templateName,
    bool isTemplateAnalysis = false,
    bool loadContext = false,
    List<Part>? partsToLoad,
    required String errorPrefix,
  }) async {
    if (_requestToken != null || disposed) return;
    final profile = currentProfile;
    final token = CancelToken();
    _requestToken = token;
    isRequesting.value = true;
    var removeEmpty = false;

    try {
      if (partsToLoad != null && partsToLoad.isNotEmpty) {
        final ok = await _loadMultiPartContexts(
          partsToLoad,
          token,
          showNoSubtitleNotice: prompt == null,
        );
        if (!_isCurrentRequest(token) || !ok) return;
      } else if (loadContext && !hasVideoContext.value) {
        await _loadVideoContext(token);
        if (!_isCurrentRequest(token) || !hasVideoContext.value) return;
      }
      if (prompt == null || !_isCurrentRequest(token)) return;

      final scope = _resolveMultiPartPromptScope(
        prompt,
        isTemplateAnalysis: isTemplateAnalysis,
      );

      final response = ChatMessage(
        role: 'assistant',
        content: '',
        isStreaming: true,
        defaultPartPage: scope.defaultPartPage,
      );
      _responseMessage = response;
      messages.addAll([
        ChatMessage(
          role: 'user',
          content: prompt,
          templateName: templateName,
          apiContent: scope.apiContent,
        ),
        response,
      ]);

      await _streamResponse(token, response, profile);
    } catch (e) {
      if (_isCurrentRequest(token)) {
        removeEmpty = true;
        if (e is! DioException || !CancelToken.isCancel(e)) {
          SmartDialog.showToast('$errorPrefix: $e');
        }
      }
    } finally {
      _finishRequest(token, removeEmpty: removeEmpty);
    }
  }

  void cancelRequest() {
    final token = _requestToken;
    if (token == null) return;
    token.cancel('用户停止请求');
    _finishRequest(token, removeEmpty: true);
  }

  void _finishRequest(CancelToken token, {bool removeEmpty = false}) {
    // 停止后可以立即重发，旧请求的 finally 不能结束新请求。
    if (!identical(_requestToken, token)) return;
    final response = _responseMessage;
    _requestToken = null;
    _responseMessage = null;
    loadingPartPages.clear();
    if (response != null) {
      response.finish();
      if (removeEmpty && !response.hasContent && !response.hasReasoning) {
        messages.remove(response);
      }
    }
    isRequesting.value = false;
  }

  Future<void> _streamResponse(
    CancelToken token,
    ChatMessage response,
    Map<String, String> profile,
  ) async {
    final video = hasVideoContext.value;
    await receiveAnswer(
      response,
      AiChatService.streamChat(
        messages: ChatPrompt.build(
          messages.skip(_contextLoadIndex < 0 ? 0 : _contextLoadIndex),
          video: video ? _cachedVideoContext : null,
          chapters: video ? _cachedMultiPartBaseContext : null,
        ),
        profile: profile,
        model: profile['model'] ?? '',
        reasoningEffort: profile['effort'],
        cancelToken: token,
      ),
      current: () => _isCurrentRequest(token),
    );
  }

  void clearMessages() {
    cancelRequest();
    _hideSubtitleWarning();
    messages.clear();
    loadedParts.clear();
    loadingPartPages.clear();
    newlyAddedPartPages.clear();
    _pendingFocusPartPages.clear();
    hasVideoContext.value = false;
    _cachedVideoContext = null;
    _cachedMultiPartBaseContext = null;
    _contextLoadIndex = -1;
  }
}
