import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/common/widgets/pendant_avatar.dart';
import 'package:pilinarafuture/common/widgets/video_card/video_card_h.dart';
import 'package:pilinarafuture/design/list_editor_dialog.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/domain/user_visibility.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/people/data/directory.dart';
import 'package:pilinarafuture/features/search/application/previews.dart';
import 'package:pilinarafuture/features/search/presentation/session.dart';
import 'package:pilinarafuture/models/common/search/search_type.dart';
import 'package:pilinarafuture/models/search/result.dart';
import 'package:pilinarafuture/models/search/search_esports.dart';
import 'package:pilinarafuture/models/video_reply_preview.dart';
import 'package:pilinarafuture/models_new/match/match_info/contest.dart';
import 'package:pilinarafuture/models_new/match/match_info/season.dart';
import 'package:pilinarafuture/models_new/match/match_info/team.dart';
import 'package:pilinarafuture/pages/search_panel/all/controller.dart';
import 'package:pilinarafuture/pages/search_panel/all/view.dart';
import 'package:pilinarafuture/pages/search_panel/all/widgets/activity.dart';
import 'package:pilinarafuture/pages/search_panel/all/widgets/esports.dart';
import 'package:pilinarafuture/pages/search_panel/all/widgets/user.dart';
import 'package:pilinarafuture/pages/search_panel/controller.dart';
import 'package:pilinarafuture/pages/search_panel/keyword_editor.dart';
import 'package:pilinarafuture/pages/search_panel/live/widgets/item.dart';
import 'package:pilinarafuture/pages/search_panel/pgc/widgets/item.dart';
import 'package:pilinarafuture/pages/search_panel/user/controller.dart';
import 'package:pilinarafuture/pages/search_panel/user/view.dart';
import 'package:pilinarafuture/pages/search_panel/user/widgets/item.dart';
import 'package:pilinarafuture/pages/search_panel/video/view.dart';
import 'package:pilinarafuture/presentation/pagination.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/storage/boxes.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';

SearchResultController _session() {
  final session = SearchResultController('filter-test')..start();
  addTearDown(session.dispose);
  return session;
}

class _Users extends SearchUserController {
  _Users() : super(session: _session(), searchType: .bili_user);

  @override
  Future<LoadingState<SearchUserData>> customGetData() async => Success(
    SearchUserData(
      list: [
        SearchUserItemModel(mid: 100, uname: 'first'),
        SearchUserItemModel(mid: 101, uname: 'other'),
      ],
    ),
  );

  @override
  Future<void> onLoadMore() async {}
}

class _SearchController extends SearchAllController {
  _SearchController({super.searchType = SearchType.all, super.previews})
    : super(session: _session());

  final responses = <LoadingState<SearchVideoData>>[];
  final requestedPages = <int>[];
  bool loadMoreEnabled = false;
  int requests = 0;

  @override
  Future<LoadingState<SearchVideoData>> customGetData() async {
    requests++;
    requestedPages.add(page);
    return responses.removeAt(0);
  }

  @override
  Future<void> onLoadMore() async {
    if (loadMoreEnabled) await super.onLoadMore();
  }

  void seed(SearchVideoData data) {
    responses.add(Success(data));
  }
}

class _PagingController
    extends SearchPanelController<SearchVideoData, SearchVideoItemModel> {
  _PagingController({required super.searchType}) : super(session: _session());

  final responses = <SearchVideoData>[];
  int requests = 0;

  @override
  Future<LoadingState<SearchVideoData>> customGetData() async {
    requests++;
    return Success(responses.removeAt(0));
  }
}

SearchVideoItemModel _video(String title, [int aid = 1, String? tag]) =>
    SearchVideoItemModel.fromJson({
      'aid': aid,
      'review': 0, // 过滤测试不请求评论预览。
      'title': title,
      'tag': tag,
      'mid': 100,
      'author': '作者',
      'duration': '01:00',
      'pubdate': 1700000000,
    });

SearchActivity _activity(String title) => SearchActivity(
  title: title,
  url: 'https://live.bilibili.com/1',
);

SearchUser _user(String name, {List<SearchVideoItemModel>? videos}) =>
    SearchUser(
      mid: 100,
      uname: name,
      level: 1,
      res: videos,
    );

SearchPgcItemModel _pgc(String title) => SearchPgcItemModel.fromJson({
  'title': title,
  'season_type_name': '番剧',
});

MatchContest _contest(String title) => MatchContest(
  id: 1,
  season: MatchSeason(title: title),
  homeTeam: MatchTeam(title: '主队'),
  awayTeam: MatchTeam(title: '客队'),
  liveRoom: 1,
);

SearchVideoData _mixedData() =>
    SearchVideoData(
        numResults: 100,
        list: [_video('保留视频'), _video('排除视频', 2)],
      )
      ..searchActivity = [_activity('保留活动'), _activity('排除活动')]
      ..searchUser = [_user('保留用户'), _user('排除用户')]
      ..searchMedia = [_pgc('保留番剧'), _pgc('排除番剧')]
      ..searchEsports = SearchEsports(contest: [_contest('保留赛事')]);

Future<void> _pumpPanel(
  WidgetTester tester,
  _SearchController controller,
) async {
  tester.view.physicalSize = const Size(1000, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final isAll = controller.searchType == SearchType.all;
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: isAll
            ? SearchAllPanel(
                session: controller.session,
                create: ({required session, required searchType}) => controller,
                searchType: SearchType.all,
              )
            : SearchVideoPanel(
                session: controller.session,
                create: ({required session, required searchType}) => controller,
                searchType: SearchType.video,
              ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

List<SearchVideoItemModel> _visibleVideos(WidgetTester tester) => tester
    .widgetList<VideoCardH>(find.byType(VideoCardH))
    .map((card) => card.videoItem as SearchVideoItemModel)
    .toList();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory tempDir;
  late bool previousShowDecorate;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp(
      'pilinarafuture-search-test-',
    );
    Hive.init(tempDir.path);
    localBoxes.setting = await Hive.openBox('setting');
    localBoxes.localCache = await Hive.openBox('localCache');
    // 搜索筛选测试无需联网查询用户头像挂件。
    previousShowDecorate = PendantAvatar.showDecorate;
    PendantAvatar.showDecorate = false;
  });

  tearDownAll(() async {
    PendantAvatar.showDecorate = previousShowDecorate;
    await Hive.close();
    await tempDir.delete(recursive: true);
  });

  testWidgets('直播卡片保留标题，缺失分类和主播名或大字号时不溢出', (tester) async {
    for (final extra in [false, true]) {
      final item = SearchLiveItemModel.fromJson({
        'title': '这是非常长的直播间标题和副标题' * 5,
        'roomid': 12,
        'online': 25002,
        if (extra) 'cate_name': '分类' * 12,
        if (extra) 'uname': '主播昵称' * 10,
      });
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.8)),
            child: Center(
              child: SizedBox(
                width: 158,
                height: 240,
                child: LiveItem(liveItem: item),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.textContaining('非常长', findRichText: true), findsWidgets);
      expect(tester.takeException(), isNull);
    }
  });

  test('视频标签按需拆分，保留原始值且源内容变化时失效', () {
    final video = _video('title', 1, ' a, ,英语, c++, ,');
    final tags = video.tags;
    expect(tags, ['a', '英语', 'c++']);
    expect(video.tags, same(tags));
    expect(() => tags.add('x'), throwsUnsupportedError);
    video.tag = 'new';
    expect(video.tags, ['new']);
    expect(tags.first, 'a');
    video.tag = null;
    expect(video.tags, isEmpty);
  });

  testWidgets('整页用户被屏蔽后可继续，失败保留页码，空尾页给出规则提示', (tester) async {
    SearchVideoData hidden() => SearchVideoData.fromJson({
      'result': [
        {'mid': '10'},
      ],
    }, visibility: UserVisibility(blocked: {10}, allowed: (_) => false));
    final controller = _SearchController()
      ..loadMoreEnabled = true
      ..seed(hidden())
      ..responses.add(const Failure('offline'))
      ..seed(hidden())
      ..seed(SearchVideoData(list: []));
    await _pumpPanel(tester, controller);
    expect(controller.requestedPages, [1]);
    expect(controller.isEnd, isFalse);
    expect(find.text('当前页结果已被过滤'), findsOneWidget);
    for (final label in ['继续加载', '重试加载', '继续加载']) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }
    expect(controller.requestedPages, [1, 2, 2, 3]);
    expect(controller.isEnd, isTrue);
    expect(find.text('没有更多结果，请调整过滤规则'), findsOneWidget);
    expect(find.byType(PaginationButton), findsNothing);
  });

  testWidgets('推荐流规则整页命中后保留首屏分区与后续视频', (tester) async {
    await tester.runAsync(
      () => prefs.writeAll([
        K.applyFilterToSearch.to(true),
        K.banWordForRecommend.to('隐藏'),
      ]),
    );
    addTearDown(
      () => prefs.writeAll([
        K.applyFilterToSearch.clear,
        K.banWordForRecommend.clear,
      ]),
    );
    final keep = _video('保留', 2);
    final controller = _SearchController()
      ..seed(
        SearchVideoData(list: [_video('隐藏')])
          ..searchActivity = [_activity('活动')],
      )
      ..seed(SearchVideoData(list: [keep]));
    await _pumpPanel(tester, controller);
    expect(find.byType(SearchActivityItem), findsOneWidget);
    await tester.tap(find.text('继续加载'));
    await tester.pumpAndSettle();
    expect(controller.requestedPages, [1, 2]);
    expect(_visibleVideos(tester), [keep]);
    expect(find.byType(SearchActivityItem), findsOneWidget);
    expect(find.byType(PaginationButton), findsNothing);
  });

  testWidgets('自动加载失败停在原列表，命中下一页时恢复自动加载', (tester) async {
    final keep = _video('保留');
    final next = _video('新增', 2);
    final controller = _SearchController()
      ..loadMoreEnabled = true
      ..seed(SearchVideoData(list: [keep]))
      ..responses.add(const Failure('offline'))
      ..seed(SearchVideoData(list: [next]))
      ..seed(SearchVideoData(list: []));
    await _pumpPanel(tester, controller);
    expect(controller.requestedPages, [1, 2]);
    expect(_visibleVideos(tester), [keep]);
    await tester.tap(find.text('重试加载'));
    await tester.pumpAndSettle();
    expect(controller.requestedPages, [1, 2, 2, 3]);
    expect(_visibleVideos(tester), [keep, next]);
    expect(controller.isEnd, isTrue);
  });

  testWidgets('小幅滚动复用可见卡片，修改过滤条件时替换行', (tester) async {
    final rows = List.generate(90, (index) => _video('视频 $index', index + 1));
    final controller = _SearchController(searchType: .video)
      ..seed(SearchVideoData(list: rows));
    await _pumpPanel(tester, controller);
    VideoCardH first() =>
        tester.widget<VideoCardH>(find.byType(VideoCardH).first);
    final tile = first();
    for (var i = 1; i <= 5; i++) {
      controller.scrollController.jumpTo(i * 2.0);
      await tester.pump();
      expect(first(), same(tile));
    }
    controller.excludeKeywords.add(r'视频 0$');
    await tester.pumpAndSettle();
    expect(first().videoItem, same(rows[1]));
  });

  testWidgets('主账号和评论规则变化时撤下旧预览，延迟响应不能串回', (tester) async {
    final user = LoginAccount(
      BiliCookieJar.fromJson({'DedeUserID': '42'}),
      null,
      null,
    );
    activeAccounts.apply({.heartbeat: user}, hasLogin: true);
    addTearDown(() => activeAccounts.restore([]));
    final reads = <Completer<LoadingState<VideoReplyPreview?>>>[];
    final cache = SearchPreviews(
      read: (aid, token) {
        final read = Completer<LoadingState<VideoReplyPreview?>>();
        reads.add(read);
        return read.future;
      },
    );
    final row = _video('标题');
    (row.stat as SearchStat).reply = 1;
    final controller = _SearchController(previews: cache)
      ..seed(SearchVideoData(list: [row]));
    await _pumpPanel(tester, controller);
    void show(String text) => reads.last.complete(
      Success(VideoReplyPreview(author: '作者', text: text)),
    );
    show('旧预览');
    await tester.pumpAndSettle();
    expect(find.text('作者：旧预览'), findsOneWidget);
    activeAccounts.apply({.main: user}, hasLogin: true);
    await tester.pumpAndSettle();
    expect(reads, hasLength(2));
    expect(find.text('作者：旧预览'), findsNothing);
    final pending = reads.last;
    addTearDown(() => prefs.write(K.banWordForReply.clear));
    await tester.runAsync(() => prefs.write(K.banWordForReply.to('过滤词')));
    await tester.pumpAndSettle();
    expect(reads, hasLength(3));
    show('新预览');
    pending.complete(
      const Success(VideoReplyPreview(author: '作者', text: '迟到')),
    );
    await tester.pumpAndSettle();
    expect(find.text('作者：新预览'), findsOneWidget);
    expect(find.text('作者：迟到'), findsNothing);
    expect(controller.requests, 1);
  });

  test('关键词沿用正则 OR、忽略大小写、排除优先和 null 放行', () {
    final controller = _SearchController();
    addTearDown(controller.dispose);
    final titles = <String?>['CAT', 'dog 2', 'cat ad', 'fish', null];
    expect(controller.filterKeywords(titles, (title) => title), same(titles));
    controller.includeKeywords.addAll(['cat', r'^dog \d$']);
    controller.excludeKeywords.add('ad');
    expect(
      controller.filterKeywords(titles, (title) => title),
      ['CAT', 'dog 2', null],
    );
    expect(titles, ['CAT', 'dog 2', 'cat ad', 'fish', null]);
  });

  test('视频模型读取单数 tag，允许缺失和空值', () {
    expect(_video('标题', 1, '世界历史,C++').tag, '世界历史,C++');
    expect(_video('标题').tag, isNull);
    expect(_video('标题', 1, '').tag, isEmpty);
    expect(SearchVideoItemModel.fromJson({'title': '标题'}).tag, isNull);
  });

  test('标签按字面子串匹配，忽略大小写，不跨标签或匹配标题', () {
    final controller = _SearchController();
    addTearDown(controller.dispose);
    final items = [
      (title: '普通标题', tags: ['世界历史', 'C++入门', '[VLOG]']),
      (title: '历史 C++ [vlog]', tags: ['生活']),
      (title: '普通标题', tags: ['C语言', '历史知识分享']),
    ];
    List<({String title, List<String> tags})> filtered() =>
        controller.filterKeywords(
          items,
          (item) => item.title,
          getTags: (item) => item.tags,
        );
    controller.includeKeywords.add('#历史');
    expect(filtered(), [items[0], items[2]]);
    controller.includeKeywords.value = ['#c++'];
    expect(filtered(), [items[0]]);
    controller.includeKeywords.value = ['#[vlog]'];
    expect(filtered(), [items[0]]);
    controller.includeKeywords.value = ['#历史,C++'];
    expect(filtered(), isEmpty);
    controller.includeKeywords.value = ['#历史.*'];
    expect(filtered(), isEmpty);
  });

  test('标题和标签包含项为 OR，任一排除项命中均隐藏', () {
    final controller = _SearchController();
    addTearDown(controller.dispose);
    final items = [
      (title: '教程 1', tags: <String>[]),
      (title: '应用展示', tags: ['Flutter实战']),
      (title: '教程 2', tags: ['广告推广']),
      (title: '付费课程', tags: ['Flutter']),
      (title: '其他内容', tags: ['生活']),
    ];
    controller.includeKeywords.addAll([r'^教程 \d$', '#flutter']);
    controller.excludeKeywords.addAll(['付费', '#广告']);
    expect(
      controller.filterKeywords(
        items,
        (item) => item.title,
        getTags: (item) => item.tags,
      ),
      [items[0], items[1]],
    );
    expect(items, hasLength(5));
  });

  test('无标签视频不命中标签规则，非视频忽略标签，空标题仍参与标签过滤', () {
    final controller = _SearchController();
    addTearDown(controller.dispose);
    final items = <({String? title, List<String>? tags})>[
      (title: '视频', tags: []),
      (title: null, tags: ['世界历史']),
      (title: null, tags: []),
      (title: '用户', tags: null),
    ];
    List<({String? title, List<String>? tags})> filtered() =>
        controller.filterKeywords(
          items,
          (item) => item.title,
          getTags: (item) => item.tags,
        );
    controller.includeKeywords.add('#历史');
    expect(filtered(), [items[1], items[3]]);
    controller.includeKeywords.add('不匹配');
    expect(filtered(), [items[1]]);
    controller.includeKeywords.clear();
    controller.excludeKeywords.add('#历史');
    expect(filtered(), [items[0], items[2], items[3]]);
  });

  test('转义井号仍匹配标题，不读取标签', () {
    final controller = _SearchController();
    addTearDown(controller.dispose);
    controller.includeKeywords.add(r'\#历史');
    expect(
      controller.filterKeywords(['#历史故事', '历史故事'], (title) => title),
      ['#历史故事'],
    );
  });

  for (final type in [SearchType.all, SearchType.video]) {
    testWidgets('$type 标签过滤接入显示、逐个标签匹配并可清除恢复', (tester) async {
      final shown = _video('标签命中', 1, ' 世界历史 , C++入门 ');
      final titleOnly = _video('历史', 2, '生活');
      final missing = _video('无标签', 3);
      final excluded = _video('标签排除', 4, '历史知识分享,广告');
      final data = SearchVideoData(list: [shown, titleOnly, missing, excluded]);
      final controller = _SearchController(searchType: type)..seed(data);
      controller.includeKeywords.add('#历史');
      controller.excludeKeywords.add('#广告');
      await _pumpPanel(tester, controller);
      expect(_visibleVideos(tester), [shown]);
      expect(controller.loadingState.value.data, data.list);
      expect(find.text('继续加载'), findsOneWidget);

      controller.includeKeywords.value = ['#c++'];
      await tester.pumpAndSettle();
      expect(_visibleVideos(tester), [shown]);

      controller.includeKeywords.value = ['#历史 , C++'];
      await tester.pumpAndSettle();
      expect(_visibleVideos(tester), isEmpty);
      expect(find.text('当前页结果已被关键词过滤'), findsOneWidget);

      controller.includeKeywords.clear();
      controller.excludeKeywords.clear();
      await tester.pumpAndSettle();
      expect(_visibleVideos(tester), data.list);
      expect(controller.requests, 1);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('综合搜索标签条件保留非视频分区，普通词仍筛选这些分区', (tester) async {
    final data = _mixedData();
    final controller = _SearchController()..seed(data);
    controller.includeKeywords.add('#历史');
    controller.excludeKeywords.add('#保留');
    await _pumpPanel(tester, controller);
    expect(_visibleVideos(tester), isEmpty);
    expect(find.byType(SearchActivityItem), findsNWidgets(2));
    expect(find.byType(SearchAllUserItem), findsNWidgets(2));
    expect(find.byType(SearchPgcItem), findsNWidgets(2));
    expect(find.byType(SearchEsportsItem), findsOneWidget);

    controller.includeKeywords.add('保留');
    controller.excludeKeywords.add('排除');
    await tester.pumpAndSettle();
    expect(_visibleVideos(tester), [data.list!.first]);
    expect(find.byType(SearchActivityItem), findsOneWidget);
    expect(find.byType(SearchAllUserItem), findsOneWidget);
    expect(find.byType(SearchPgcItem), findsOneWidget);
    expect(find.byType(SearchEsportsItem), findsOneWidget);
  });

  testWidgets('视频列表混入的直播和课堂忽略标签条件', (tester) async {
    final live = _video('直播', 1)..isLive = true;
    final course = _video('课堂', 2)..isPugv = true;
    final video = _video('普通视频', 3);
    final controller = _SearchController(searchType: SearchType.video)
      ..seed(SearchVideoData(list: [live, course, video]));
    controller.includeKeywords.add('#历史');
    await _pumpPanel(tester, controller);
    expect(_visibleVideos(tester), [live, course]);
  });

  testWidgets('标签筛选后追加分页仍过滤新结果，清除可恢复全部已加载视频', (tester) async {
    final first = _video('首屏视频', 1, '生活');
    final shown = _video('后续视频', 2, '世界历史');
    final hidden = _video('后续无标签', 3);
    final controller = _SearchController()
      ..seed(SearchVideoData(list: [first]));
    controller.includeKeywords.add('#历史');
    await _pumpPanel(tester, controller);
    expect(_visibleVideos(tester), isEmpty);
    controller.seed(SearchVideoData(list: [shown, hidden]));
    await controller.queryData(false);
    await tester.pumpAndSettle();
    expect(_visibleVideos(tester), [shown]);
    expect(controller.page, 3);

    controller.includeKeywords.clear();
    await tester.pumpAndSettle();
    expect(_visibleVideos(tester), [first, shown, hidden]);
    expect(controller.requests, 2);
  });

  testWidgets('用户昵称筛选使用原昵称，清除后恢复全部用户', (tester) async {
    final users = _Users();
    await tester.runAsync(() => people.setRemark(101, 'first'));
    addTearDown(() => people.setRemark(101, ''));
    users.includeKeywords.add('first');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SearchUserPanel(
            session: users.session,
            searchType: .bili_user,
            create: ({required session, required searchType}) => users,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<SearchUserItem>(find.byType(SearchUserItem)).item.mid,
      100,
    );
    await tester.tap(find.byIcon(Icons.filter_list));
    await tester.pumpAndSettle();
    expect(find.text('关键词过滤'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(InputChip),
        matching: find.byIcon(Icons.clear),
      ),
    );
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(SearchUserItem), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('编辑器拒绝空标签，标签特殊字符按字面接受，标题仍校验正则', (tester) async {
    final controller = _SearchController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SearchKeywordEditor(controller),
        ),
      ),
    );
    await tester.tap(find.text('添加包含词'));
    await tester.pumpAndSettle();
    final editor = tester.widget<ListEditorDialog>(
      find.byType(ListEditorDialog),
    );
    expect(editor.hintText, contains('#'));
    expect(editor.validator!('#'), '请输入 # 后的标签文字');
    expect(editor.validator!('#   '), '请输入 # 后的标签文字');
    expect(editor.validator!('#C++'), isNull);
    expect(editor.validator!('#['), isNull);
    expect(editor.validator!('['), '无效的正则表达式');
    expect(editor.validator!(r'\#历史'), isNull);
  });

  testWidgets('各顶层类型过滤，原始结果不变，清空词条恢复', (tester) async {
    final data = _mixedData();
    final controller = _SearchController()..seed(data);
    controller.includeKeywords.add('保留');
    controller.excludeKeywords.add('排除');
    await _pumpPanel(tester, controller);

    expect(controller.requests, 1);
    expect(controller.page, 2);
    expect(controller.isEnd, isFalse);
    expect(controller.pubBeginDate.day, 1);
    expect(controller.pubEndDate.isAfter(controller.pubBeginDate), isTrue);
    expect(_visibleVideos(tester), [data.list!.first]);
    expect(find.byType(SearchActivityItem), findsOneWidget);
    expect(find.byType(SearchAllUserItem), findsOneWidget);
    expect(find.byType(SearchPgcItem), findsOneWidget);
    expect(find.byType(SearchEsportsItem), findsOneWidget);
    expect(data.list, hasLength(2));
    expect(data.searchActivity, hasLength(2));
    expect(data.searchUser, hasLength(2));
    expect(data.searchMedia, hasLength(2));

    controller.includeKeywords.clear();
    controller.excludeKeywords.clear();
    await tester.pumpAndSettle();
    expect(_visibleVideos(tester), data.list);
    expect(find.byType(SearchActivityItem), findsNWidgets(2));
    expect(find.byType(SearchAllUserItem), findsNWidgets(2));
    expect(find.byType(SearchPgcItem), findsNWidgets(2));
    expect(find.text('继续加载'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final videos in <List<SearchVideoItemModel>?>[null, []]) {
    testWidgets('原始视频为 $videos 时仍显示非视频分区', (tester) async {
      final data = _mixedData()..list = videos;
      final controller = _SearchController()..seed(data);
      await _pumpPanel(tester, controller);
      expect(find.byType(SearchActivityItem), findsNWidgets(2));
      expect(find.byType(SearchAllUserItem), findsNWidgets(2));
      expect(find.byType(SearchPgcItem), findsNWidgets(2));
      expect(find.byType(SearchEsportsItem), findsOneWidget);
      expect(find.byType(HttpError), findsNothing);
      expect(find.text('继续加载'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('视频全部过滤时保留其他分区和视频分页入口', (tester) async {
    final data = _mixedData();
    final controller = _SearchController()..seed(data);
    controller.excludeKeywords.add('视频');
    await _pumpPanel(tester, controller);
    expect(find.byType(VideoCardH), findsNothing);
    expect(find.byType(SearchAllUserItem), findsNWidgets(2));
    expect(find.text('当前页结果已被关键词过滤'), findsNothing);
    expect(find.text('继续加载'), findsOneWidget);
  });

  testWidgets('全部类型过滤为空，仍可清除关键词恢复', (tester) async {
    final controller = _SearchController()..seed(_mixedData());
    controller.includeKeywords.add('不匹配');
    await _pumpPanel(tester, controller);
    expect(find.text('当前页结果已被关键词过滤'), findsOneWidget);
    expect(find.byType(Divider), findsNothing);
    expect(find.text('继续加载'), findsOneWidget);

    controller.includeKeywords.clear();
    await tester.pumpAndSettle();
    expect(find.byType(SearchEsportsItem), findsOneWidget);
    expect(find.byType(VideoCardH), findsNWidgets(2));
  });

  testWidgets('仅非视频结果也能响应过滤与清除', (tester) async {
    final controller = _SearchController()
      ..seed(SearchVideoData()..searchActivity = [_activity('活动')]);
    await _pumpPanel(tester, controller);
    controller.excludeKeywords.add('活动');
    await tester.pumpAndSettle();
    expect(find.byType(SearchActivityItem), findsNothing);
    expect(find.text('当前页结果已被关键词过滤'), findsOneWidget);
    expect(find.text('没有更多结果，请调整或清除关键词'), findsOneWidget);
    expect(find.text('继续加载'), findsNothing);
    controller.excludeKeywords.clear();
    await tester.pumpAndSettle();
    expect(find.byType(SearchActivityItem), findsOneWidget);
  });

  testWidgets('PGC 跨高亮片段和已解码实体匹配', (tester) async {
    final media = _pgc('猫<em class="keyword">咪</em>&amp;狗');
    final controller = _SearchController()
      ..seed(SearchVideoData()..searchMedia = [media]);
    controller.includeKeywords.add(r'^猫咪&狗$');
    await _pumpPanel(tester, controller);
    expect(find.byType(SearchPgcItem), findsOneWidget);
    controller.excludeKeywords.add('咪&狗');
    await tester.pumpAndSettle();
    expect(find.byType(SearchPgcItem), findsNothing);
    expect(find.byType(Divider), findsNothing);
  });

  testWidgets('UP 匹配原昵称，不过滤卡片内附带视频', (tester) async {
    final nested = _video('排除视频');
    final user = _user('原昵称', videos: [nested]);
    addTearDown(() => people.setRemark(100, ''));
    await tester.runAsync(() => people.setRemark(100, '本地备注'));
    final controller = _SearchController()
      ..seed(SearchVideoData()..searchUser = [user]);
    controller.includeKeywords.add('原昵称');
    controller.excludeKeywords.add('排除');
    await _pumpPanel(tester, controller);
    expect(find.byType(SearchAllUserItem), findsOneWidget);
    expect(find.text('排除视频'), findsOneWidget);
    expect(user.res, [nested]);

    controller.includeKeywords.value = ['本地备注'];
    await tester.pumpAndSettle();
    expect(find.byType(SearchAllUserItem), findsNothing);
  });

  testWidgets('赛事仅按原第一场过滤，不改选第二场', (tester) async {
    final esports = SearchEsports(
      contest: [_contest('排除赛事'), _contest('保留赛事')],
    );
    final controller = _SearchController()
      ..seed(SearchVideoData()..searchEsports = esports);
    controller.includeKeywords.add('保留');
    await _pumpPanel(tester, controller);
    expect(find.byType(SearchEsportsItem), findsNothing);
    expect(find.byType(Divider), findsNothing);
    expect(esports.contest, hasLength(2));

    controller.includeKeywords.clear();
    await tester.pumpAndSettle();
    expect(find.text('排除赛事'), findsOneWidget);
    expect(find.text('保留赛事'), findsNothing);
  });

  testWidgets('空赛事和空分区不生成占位或分隔线', (tester) async {
    final controller = _SearchController()
      ..seed(
        SearchVideoData()
          ..searchEsports = SearchEsports(contest: [])
          ..searchMedia = [],
      );
    await _pumpPanel(tester, controller);
    expect(find.byType(HttpError), findsOneWidget);
    expect(find.byType(SearchEsportsItem), findsNothing);
    expect(find.byType(Divider), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final type in [SearchType.all, SearchType.video]) {
    testWidgets('$type 过滤后删除实际条目而非原始下标', (tester) async {
      final first = _video('隐藏', 1);
      final second = _video('保留 B', 2);
      final third = _video('保留 C', 3);
      final controller = _SearchController(searchType: type)
        ..seed(SearchVideoData(list: [first, second, third]));
      controller.includeKeywords.add('保留');
      await _pumpPanel(tester, controller);
      expect(_visibleVideos(tester), [second, third]);
      tester.widget<VideoCardH>(find.byType(VideoCardH).first).onRemove!();
      await tester.pumpAndSettle();
      expect(controller.loadingState.value.data, [first, third]);
      expect(_visibleVideos(tester), [third]);
    });
  }

  testWidgets('视频分页保留首屏分区，空尾页通知收起加载入口', (tester) async {
    final activity = _activity('保留活动');
    final controller = _SearchController()
      ..seed(
        SearchVideoData(list: [_video('隐藏视频')])..searchActivity = [activity],
      );
    controller.includeKeywords.add('保留');
    await _pumpPanel(tester, controller);
    expect(find.text('继续加载'), findsOneWidget);
    final nextVideo = _video('保留视频', 2);
    controller.responses.add(Success(SearchVideoData(list: [nextVideo])));
    await controller.queryData(false);
    await tester.pumpAndSettle();
    expect(controller.searchActivity, [activity]);
    expect(_visibleVideos(tester), [nextVideo]);
    expect(controller.page, 3);

    controller.responses.add(Success(SearchVideoData(list: [])));
    await controller.queryData(false);
    await tester.pumpAndSettle();
    expect(controller.isEnd, isTrue);
    expect(controller.page, 3);
    expect(find.text('继续加载'), findsNothing);
    expect(find.byType(SearchActivityItem), findsOneWidget);
    expect(_visibleVideos(tester), [nextVideo]);
    expect(controller.requests, 3);
  });

  for (final type in SearchType.values) {
    test('$type 公共分页未启用关键词时也通知空尾页，不丢数据或重复请求', () async {
      final video = _video('视频');
      final controller = _PagingController(searchType: type);
      addTearDown(controller.dispose);
      controller.responses.addAll([
        SearchVideoData(list: [video]),
        SearchVideoData(list: []),
      ]);
      await controller.queryData();
      final endStates = <bool>[];
      final subscription = controller.loadingState.listenChanges((_) {
        endStates.add(controller.isEnd);
      });
      addTearDown(subscription);
      await controller.onLoadMore();
      expect(controller.hasKeywordFilter, isFalse);
      expect(endStates, [true]);
      expect(controller.loadingState.value.data, [video]);
      expect(controller.page, 2);
      await controller.onLoadMore();
      expect(controller.requests, 2);
      expect(endStates, [true]);
    });
  }

  testWidgets('推荐流过滤和关键词叠加，清空关键词不复活推荐屏蔽项', (tester) async {
    await tester.runAsync(
      () => prefs.writeAll([
        K.applyFilterToSearch.to(true),
        K.banWordForRecommend.to('推荐屏蔽'),
      ]),
    );
    addTearDown(
      () => prefs.writeAll([
        K.applyFilterToSearch.clear,
        K.banWordForRecommend.clear,
      ]),
    );
    final blocked = _video('保留 推荐屏蔽', 1);
    final shown = _video('保留', 2);
    final keywordHidden = _video('关键词隐藏', 3);
    final data = SearchVideoData(list: [blocked, shown, keywordHidden]);
    final controller = _SearchController()..seed(data);
    controller.includeKeywords.add('保留');
    await _pumpPanel(tester, controller);
    expect(_visibleVideos(tester), [shown]);
    expect(controller.loadingState.value.data, [shown, keywordHidden]);
    controller.includeKeywords.clear();
    await tester.pumpAndSettle();
    expect(_visibleVideos(tester), [shown, keywordHidden]);
  });

  testWidgets('PGC 位于末尾时保留原卡片底边，过滤卡片时同时移除底边', (tester) async {
    final controller = _SearchController()
      ..seed(SearchVideoData()..searchMedia = [_pgc('番剧')]);
    await _pumpPanel(tester, controller);
    expect(find.byType(SearchPgcItem), findsOneWidget);
    expect(find.byType(Divider), findsOneWidget);
    controller.excludeKeywords.add('番剧');
    await tester.pumpAndSettle();
    expect(find.byType(SearchPgcItem), findsNothing);
    expect(find.byType(Divider), findsNothing);
  });

  testWidgets('过滤空态手动加载到末页后更新提示', (tester) async {
    final controller = _SearchController()
      ..seed(SearchVideoData(list: [_video('隐藏视频')]))
      ..loadMoreEnabled = true;
    controller.includeKeywords.add('不匹配');
    controller.responses.add(Success(SearchVideoData(list: [])));
    await _pumpPanel(tester, controller);
    await tester.tap(find.text('继续加载'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 600));
    expect(controller.requests, 2);
    expect(find.text('继续加载'), findsNothing);
    expect(find.text('没有更多结果，请调整或清除关键词'), findsOneWidget);
  });
}
