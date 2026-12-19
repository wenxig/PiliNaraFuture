import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/common/widgets/ai_reply_filter.dart';
import 'package:pilinarafuture/common/widgets/filtered_replies.dart';
import 'package:pilinarafuture/services/ai_reply/filter.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/http/reply.dart';
import 'package:pilinarafuture/http/video.dart';
import 'package:pilinarafuture/models_new/reply/reply.dart';
import 'package:pilinarafuture/models_new/reply2reply/data.dart';
import 'package:pilinarafuture/utils/accounts.dart';
import 'package:pilinarafuture/utils/num_utils.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

/// Shorts 评论面板（抖音式底部半屏）。
///
/// 0.1.2.5-beta 起补齐两件之前缺的事：
///  · 根评论**分页拉全量**：登录走 pn 翻页，未登录走 /main 的
///    pagination_reply.next_offset 游标；首屏连续补足，滚动到底自动续，
///    旧接口只回几条时自动降级到 /main 游标接口。
///  · **楼中楼**：主评论自带 replies 先本地预览，点「查看全部」再用
///    ReplyHttp.replyReplyList 分页拉全部回复，并支持在楼中楼里回复。
///
/// 底层 lib/http/ 一行未动，面板自带网络编排。
class ShortsComments extends StatefulWidget {
  const ShortsComments({
    super.key,
    required this.aid,
    this.upMid,
    this.intro,
    required this.count,
    required this.onSent,
  });

  final int aid;
  final int? upMid;
  final String? intro;
  final int count;
  final VoidCallback onSent;

  @override
  State<ShortsComments> createState() => _ShortsCommentsState();
}

class _ShortsCommentsState extends State<ShortsComments> {
  final List<ReplyItemModel> _roots = <ReplyItemModel>[];
  final Set<int> _seen = <int>{};
  final Set<int> _likingReplies = <int>{};
  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();

  bool _loading = true;
  bool _loadingMore = false;
  bool _isEnd = false;
  bool _sending = false;
  String? _error;

  int _page = 1;
  String _nextOffset = '';
  final _pinned = <ReplyItemModel>{};
  int? _upMid;
  bool _topAdded = false;
  bool _useMainApi = false;
  int _total = 0;
  int _sort = 1; // 1 热度 / 0 时间

  _Thread? _thread;

  @override
  void initState() {
    super.initState();
    _total = widget.count;
    _scroll.addListener(_onScroll);
    _load();
  }

  @override
  void dispose() {
    _scroll
      ..removeListener(_onScroll)
      ..dispose();
    _input.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_thread != null || _loadingMore || _isEnd || _loading) return;
    if (_scroll.position.extentAfter < 240) {
      _loadMore();
    }
  }

  void _resetPaging() {
    _roots.clear();
    _seen.clear();
    _pinned.clear();
    _page = 1;
    _nextOffset = '';
    _isEnd = false;
    _topAdded = false;
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
      _useMainApi = false;
      _total = widget.count;
    });
    _resetPaging();

    // 首屏连续补几页，避免「一大堆评论只显示几条」。
    for (int i = 0; i < 4; i++) {
      final ok = await _fetchPage();
      if (!ok || _isEnd || _roots.length >= 20) break;
    }

    // 旧 /x/v2/reply 在部分稿件上只回 3 条且 pn 不递增，
    // 这时降级到 /main 的游标接口重新拉一遍。
    if (_roots.length < 5 && (widget.count > 10 || _total > 10)) {
      _useMainApi = true;
      _resetPaging();
      for (int i = 0; i < 4; i++) {
        final ok = await _fetchPage();
        if (!ok || _isEnd || _roots.length >= 20) break;
      }
    }

    if (!mounted) return;
    setState(() => _loading = false);
  }

  Future<void> _loadMore() async {
    if (_loadingMore || _isEnd || _loading) return;
    setState(() => _loadingMore = true);
    await _fetchPage();
    if (!mounted) return;
    setState(() => _loadingMore = false);
  }

  /// 拉一页根评论，返回是否成功。结果直接累积到 _roots，由调用方 setState。
  Future<bool> _fetchPage() async {
    final bool login = !_useMainApi && Accounts.main.isLogin;
    final String prevOffset = _nextOffset;
    try {
      final res = await ReplyHttp.replyList(
        isLogin: login,
        oid: widget.aid,
        nextOffset: _nextOffset,
        type: 1,
        page: _page,
        sort: _sort,
      );
      final data = res.dataOrNull;
      if (data == null) {
        _error = res.toString();
        return false;
      }

      _upMid = data.upper?.mid ?? _upMid;
      // 置顶评论只在第一页合并一次。
      if (!_topAdded) {
        _topAdded = true;
        for (final r in data.topReplies ?? <ReplyItemModel>[]) {
          _pinned.add(r);
          _addRoot(r);
        }
      }
      final list = data.replies ?? <ReplyItemModel>[];
      for (final r in list) {
        _addRoot(r);
      }

      if (login) {
        _page += 1;
        if (list.isEmpty || (_total > 0 && _roots.length >= _total)) {
          _isEnd = true;
        }
        // 旧接口翻页不生效时（去重后无新增）及时停，交给降级逻辑。
        if (list.isNotEmpty && _roots.length < 5 && _page > 3) {
          _isEnd = true;
        }
      } else {
        final cursor = data.cursor;
        _nextOffset = cursor?.paginationReply?.nextOffset ?? '';
        final allCount = cursor?.allCount;
        if (allCount != null && allCount > 0) _total = allCount;
        if (_nextOffset.isEmpty ||
            _nextOffset == prevOffset ||
            cursor?.isEnd == true ||
            list.isEmpty ||
            (_total > 0 && _roots.length >= _total)) {
          _isEnd = true;
        }
      }
      return true;
    } catch (e) {
      _error = '$e';
      return false;
    }
  }

  ReplySample _sample(ReplyItemModel r) => ReplySample.http(
    r,
    upMid: widget.upMid ?? _upMid,
    pinned: _pinned.contains(r),
  );

  void _addRoot(ReplyItemModel r) {
    final key = r.rpid;
    if (key != null && !_seen.add(key)) return;
    _roots.add(r);
  }

  // ───────────────────────── 楼中楼 ─────────────────────────

  void _openThread(ReplyItemModel root) {
    if (root.rpid == null) return;
    _thread = _Thread(root);
    setState(() {});
    _loadThread();
  }

  void _closeThread() {
    _thread = null;
    _input.clear();
    setState(() {});
  }

  Future<void> _loadThread() async {
    final t = _thread;
    if (t == null || t.loading || t.isEnd) return;
    t.loading = true;
    if (mounted) setState(() {});
    try {
      final res = await ReplyHttp.replyReplyList(
        isLogin: Accounts.main.isLogin,
        oid: widget.aid,
        root: t.root.rpid!,
        pageNum: t.page,
        type: 1,
      );
      final ReplyReplyData? data = res.dataOrNull;
      if (data == null) {
        t.error = res.toString();
      } else {
        t.error = null;
        final list = data.replies ?? <ReplyItemModel>[];
        for (final r in list) {
          final key = r.rpid;
          if (key != null && !t.seen.add(key)) continue;
          t.items.add(r);
        }
        final count = data.page?.count;
        if (count != null && count > 0) t.total = count;
        t.page += 1;
        t.isEnd =
            list.isEmpty ||
            (t.total > 0 && t.items.length >= t.total) ||
            t.page > 20;
      }
    } catch (e) {
      t.error = '$e';
    } finally {
      t.loading = false;
      if (mounted) setState(() {});
    }
  }

  // ───────────────────────── 发送 ─────────────────────────

  Future<void> _send() async {
    String text = _input.text.trim();
    if (text.isEmpty) return;
    if (!Accounts.main.isLogin) {
      SmartDialog.showToast(tr('pages.shorts.comments.showtoast_da0f191d'));
      return;
    }
    final t = _thread;
    if (t != null) {
      final toName = t.replyTo?.member?.uname;
      if (toName != null) {
        text = '回复 @$toName : $text';
      }
    }
    setState(() => _sending = true);
    final res = await VideoHttp.replyAdd(
      type: 1,
      oid: widget.aid,
      message: text,
      root: t?.root.rpid,
      parent: t?.replyTo?.rpid ?? t?.root.rpid,
    );
    if (!mounted) return;
    setState(() => _sending = false);
    if (!res.isSuccess) {
      await res.toast();
      return;
    }
    _input.clear();
    SmartDialog.showToast(tr('pages.shorts.comments.showtoast_627f93f5'));
    if (t != null) {
      t.items.clear();
      t.seen.clear();
      t.page = 1;
      t.isEnd = false;
      t.replyTo = null;
      t.error = null;
      await _loadThread();
    } else {
      widget.onSent();
      await _load();
    }
  }

  // ───────────────────────── UI ─────────────────────────

  @override
  Widget build(BuildContext context) {
    final t = _thread;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.72,
        child: Column(
          children: <Widget>[
            const SizedBox(height: 8),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            _header(t),
            const Divider(height: 1, color: Colors.white12),
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  t != null ? _threadBody(t) : _rootBody(),
                  PositionedDirectional(
                    end: 12,
                    bottom: 12,
                    child: FilteredRepliesButton(
                      oid: '${widget.aid}',
                      replyType: 1,
                      rootId: t?.root.rpid?.toString(),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: Colors.white12),
            _inputRow(t),
          ],
        ),
      ),
    );
  }

  Widget _header(_Thread? t) {
    if (t != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(
          children: <Widget>[
            IconButton(
              onPressed: _closeThread,
              icon: const Icon(
                Icons.arrow_back_ios_new,
                size: 17,
                color: Colors.white70,
              ),
            ),
            Expanded(
              child: Text(
                tr('pages.shorts.comments.text_be483a60', [
                  NumUtils.numFormat(t.total > 0 ? t.total : t.items.length),
                ]),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            IconButton(
              onPressed: () {
                t.items.clear();
                t.seen.clear();
                t.page = 1;
                t.isEnd = false;
                t.error = null;
                _loadThread();
              },
              icon: const Icon(
                Icons.refresh_outlined,
                size: 17,
                color: Colors.white54,
              ),
            ),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Text(
            tr('pages.shorts.comments.text_b6803bbd', [
              NumUtils.numFormat(_total > 0 ? _total : widget.count),
            ]),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: () {
              final next = _sort == 1 ? 0 : 1;
              _sort = next;
              _load();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.white12,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _sort == 1
                    ? tr('pages.shorts.comments.text_3658e42f')
                    : tr('pages.shorts.comments.text_5f622df4'),
                style: const TextStyle(color: Colors.white70, fontSize: 11),
              ),
            ),
          ),
          const SizedBox(width: 6),
          GestureDetector(
            onTap: _load,
            child: const Icon(
              Icons.refresh_outlined,
              size: 16,
              color: Colors.white54,
            ),
          ),
        ],
      ),
    );
  }

  Widget _rootBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_roots.isEmpty) {
      return Center(
        child: _error != null
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    tr('pages.shorts.comments.text_e86014ba', [_error]),
                    style: const TextStyle(color: Colors.white54, fontSize: 12),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),
                  TextButton(
                    onPressed: _load,
                    child: Text(tr('pages.shorts.comments.text_b8784c8d')),
                  ),
                ],
              )
            : Text(
                tr('pages.shorts.comments.text_eed92d70'),
                style: TextStyle(color: Colors.white54),
              ),
      );
    }
    return ListView.builder(
      controller: _scroll,
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: _roots.length + 1,
      itemBuilder: (context, i) =>
          i < _roots.length ? _rootTile(_roots[i]) : _footer(),
    );
  }

  Widget _footer() {
    if (_loadingMore) {
      return const Padding(
        padding: EdgeInsets.all(14),
        child: Center(
          child: SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }
    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: <Widget>[
            Text(
              tr('pages.shorts.comments.text_02bce79d', [_error]),
              style: const TextStyle(color: Colors.white38, fontSize: 11),
              textAlign: TextAlign.center,
            ),
            TextButton(
              onPressed: _loadMore,
              child: Text(tr('pages.shorts.comments.text_b8784c8d')),
            ),
          ],
        ),
      );
    }
    if (_isEnd) {
      return Padding(
        padding: const EdgeInsets.all(14),
        child: Text(
          tr('pages.shorts.comments.text_d98f10bf', [_roots.length]),
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white30, fontSize: 11),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.all(10),
      child: Center(
        child: TextButton.icon(
          onPressed: _loadMore,
          icon: const Icon(Icons.expand_more, size: 16),
          label: Text(tr('pages.shorts.comments.text_018bc601')),
        ),
      ),
    );
  }

  Widget _avatar(String? face, {double size = 32}) {
    return ClipOval(
      child: face == null || face.isEmpty
          ? Container(width: size, height: size, color: Colors.white12)
          : NetworkImgLayer(src: face, width: size, height: size),
    );
  }

  Widget _previewLike(ReplyItemModel reply) {
    final liked = reply.action == 1;
    final color = liked ? ColorScheme.of(context).primary : Colors.white38;
    return TextButton(
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        minimumSize: const Size(40, 32),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.compact,
      ),
      onPressed: () async {
        if (!Accounts.main.isLogin) {
          SmartDialog.showToast(tr('pages.shorts.comments.showtoast_14a2c5dc'));
          return;
        }
        final id = reply.rpid;
        if (id == null || !_likingReplies.add(id)) return;
        try {
          final res = await ReplyHttp.likeReply(
            type: reply.type ?? 1,
            oid: reply.oid ?? widget.aid,
            rpid: id,
            action: liked ? 0 : 1,
          );
          if (res.isSuccess) {
            reply
              ..like = (reply.like ?? 0) + (liked ? -1 : 1)
              ..action = liked ? 0 : 1;
            if (mounted) setState(() {});
          } else {
            res.toast();
          }
        } finally {
          _likingReplies.remove(id);
        }
      },
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          Text(
            '${reply.like ?? 0}',
            style: TextStyle(color: color, fontSize: 11),
          ),
          Icon(
            liked ? Icons.thumb_up_alt : Icons.thumb_up_alt_outlined,
            size: 14,
            color: color,
            semanticLabel: liked
                ? tr('pages.shorts.comments.semanticlabel_6c1fdbbf')
                : tr('pages.shorts.comments.semanticlabel_aced5d7f'),
          ),
        ],
      ),
    );
  }

  Widget _rootTile(ReplyItemModel r) {
    final member = r.member;
    final subCount = r.rcount ?? r.count ?? r.replies?.length ?? 0;
    final preview = (r.replies ?? <ReplyItemModel>[]).take(3).toList();
    return AiReplyFilter(
      intro: widget.intro,
      sample: _sample(r),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _avatar(member?.avatar),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        member?.uname ??
                            tr('pages.shorts.comments.text_0d0e1a86'),
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        r.content?.message ?? '',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: <Widget>[
                          const MarkAiReply(),
                          const Icon(
                            Icons.thumb_up_alt_outlined,
                            size: 12,
                            color: Colors.white38,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            NumUtils.numFormat(r.like ?? 0),
                            style: const TextStyle(
                              color: Colors.white38,
                              fontSize: 10,
                            ),
                          ),
                          const SizedBox(width: 14),
                          const Icon(
                            Icons.chat_bubble_outline,
                            size: 12,
                            color: Colors.white38,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            NumUtils.numFormat(subCount),
                            style: const TextStyle(
                              color: Colors.white38,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (preview.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(left: 42, top: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: preview
                      .map(
                        (s) => AiReplyFilter(
                          sample: _sample(s),
                          child: Row(
                            children: [
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.only(bottom: 3),
                                  child: Text(
                                    '${s.member?.uname ?? tr('pages.shorts.comments.text_0d0e1a86')}：${s.content?.message ?? ''}',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white54,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                              ),
                              _previewLike(s),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
            if (subCount > 0)
              Padding(
                padding: const EdgeInsets.only(left: 42, top: 4),
                child: GestureDetector(
                  onTap: () => _openThread(r),
                  child: Text(
                    tr('pages.shorts.comments.text_9ddb03d1', [
                      NumUtils.numFormat(subCount),
                    ]),
                    style: const TextStyle(
                      color: Color(0xFFFB7299),
                      fontSize: 11,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _threadBody(_Thread t) {
    if (t.items.isEmpty && t.loading) {
      return const Center(child: CircularProgressIndicator());
    }
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification.metrics.extentAfter < 240 &&
            !t.loading &&
            !t.isEnd &&
            t.error == null) {
          _loadThread();
        }
        return false;
      },
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: t.items.length + 2,
        itemBuilder: (context, i) {
          if (i == 0) return _threadRoot(t);
          if (i == t.items.length + 1) return _threadFooter(t);
          final r = t.items[i - 1];
          return AiReplyFilter(
            sample: _sample(r),
            child: GestureDetector(
              onTap: () {
                t.replyTo = r;
                setState(() {});
              },
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 6, 16, 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const MarkAiReply(),
                    _avatar(r.member?.avatar, size: 26),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            r.member?.uname ??
                                tr('pages.shorts.comments.text_0d0e1a86'),
                            style: const TextStyle(
                              color: Colors.white54,
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            r.content?.message ?? '',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            tr('pages.shorts.comments.text_be05b7d3', [
                              NumUtils.numFormat(r.like ?? 0),
                            ]),
                            style: const TextStyle(
                              color: Colors.white30,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _threadRoot(_Thread t) {
    final r = t.root;
    return AiReplyFilter(
      intro: widget.intro,
      sample: _sample(r),
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.fromLTRB(12, 4, 12, 8),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const MarkAiReply(),
            _avatar(r.member?.avatar, size: 30),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    r.member?.uname ??
                        tr('pages.shorts.comments.text_0d0e1a86'),
                    style: const TextStyle(color: Colors.white70, fontSize: 11),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    r.content?.message ?? '',
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _threadFooter(_Thread t) {
    if (t.loading) {
      return const Padding(
        padding: EdgeInsets.all(14),
        child: Center(
          child: SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }
    if (t.error != null) {
      return Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: <Widget>[
            Text(
              tr('pages.shorts.comments.text_e86014ba', [t.error]),
              style: const TextStyle(color: Colors.white38, fontSize: 11),
              textAlign: TextAlign.center,
            ),
            TextButton(
              onPressed: _loadThread,
              child: Text(tr('pages.shorts.comments.text_b8784c8d')),
            ),
          ],
        ),
      );
    }
    if (t.isEnd) {
      return Padding(
        padding: const EdgeInsets.all(14),
        child: Text(
          tr('pages.shorts.comments.text_b1382eea', [t.items.length]),
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white30, fontSize: 11),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.all(10),
      child: Center(
        child: TextButton.icon(
          onPressed: _loadThread,
          icon: const Icon(Icons.expand_more, size: 16),
          label: Text(tr('pages.shorts.comments.text_8273d8d3')),
        ),
      ),
    );
  }

  Widget _inputRow(_Thread? t) {
    String hint;
    if (!Accounts.main.isLogin) {
      hint = tr('pages.shorts.comments.label_3d1f226e');
    } else if (t != null) {
      final toName = t.replyTo?.member?.uname;
      hint = toName != null
          ? tr('pages.shorts.comments.label_d34c20a2', [toName])
          : tr('pages.shorts.comments.label_d34c20a2', [
              t.root.member?.uname ??
                  tr('pages.shorts.comments.argument_840f8447'),
            ]);
    } else {
      hint = tr('pages.shorts.comments.label_72a70e76');
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Row(
        children: <Widget>[
          Expanded(
            child: TextField(
              controller: _input,
              style: const TextStyle(color: Colors.white, fontSize: 13),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: const TextStyle(color: Colors.white38),
                isDense: true,
                filled: true,
                fillColor: Colors.white10,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
              ),
              onSubmitted: (_) => _send(),
            ),
          ),
          if (t?.replyTo != null)
            IconButton(
              tooltip: tr('pages.shorts.comments.tooltip_a8113dfc'),
              onPressed: () {
                t!.replyTo = null;
                setState(() {});
              },
              icon: const Icon(Icons.close, size: 18, color: Colors.white54),
            ),
          const SizedBox(width: 4),
          IconButton(
            onPressed: _sending ? null : _send,
            icon: _sending
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.send_rounded, color: Colors.white),
          ),
        ],
      ),
    );
  }
}

class _Thread {
  _Thread(this.root);

  final ReplyItemModel root;
  final List<ReplyItemModel> items = <ReplyItemModel>[];
  final Set<int> seen = <int>{};
  int page = 1;
  int total = 0;
  bool loading = false;
  bool isEnd = false;
  String? error;
  ReplyItemModel? replyTo;
}
