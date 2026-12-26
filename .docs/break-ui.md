# Flutter UI 边界检查

2026-12-26。本次只检查，未改生产界面。优先看 #1、#2、#3，再检查缺字段的整行构建失败。文中数字为 Flutter Debug 模式下的逻辑像素，受字体和主题影响。

共归并出 **35 项可复现问题和 1 项性能风险**。444 组截图命中异常或可疑文本，涉及 23 个场景。同一问题在多个尺寸重现会重复命中。

## 覆盖与复现

- 对主应用和两个本地 Dart 包的 1,734 个 Dart 文件做语法树扫描，提取了 684 个文件的 10,865 处候选表达式，含翻译、文本、媒体、列表数量、工具提示和控件值。会重复统计嵌套调用，也包含非 UI 同名参数。未解析的类型、可空性和后端限制不能由此推定。原始索引在本机 `build/break-ui/fields.tsv`。
- `lib/pages` 有 119 个一级目录。下列 32 个组件场景做了离线渲染，未逐个登录和操作全部路由。使用真实模型、组件和隔离的临时 Hive，横卡按实际行高及默认网格列宽单列展示。片尾作者区、评论操作区等外围控件用占位，空列表表示不传入任何行，不能据此评价所属整页空态。
- 6 组数据 × 10 种环境 × 32 个场景，共 1,920 张首帧稳定后截图。环境包括 390、320、280、2560 宽，320 宽 160% 和 200%，390 宽深色与 RTL，780×320 横屏 160%，320 宽英文文案。应用字号上限为 160%（`lib/pages/setting/pages/font_setting.dart:381`），200% 和 RTL 仅用于额外施压。默认使用 macOS 华文黑体，与设备字形和真实应用主题可能不同。
- 已有 48 个含 testWidgets 的测试文件共 283 项通过。采集器记录 Flutter 异常及可见文本中的 null、NaN、Infinity，采集通过只表示生成成功。抽查了截图，未逐张人工比对。没有实机、线上返回概率、网络图片加载或滚动帧率证据。

在仓库根执行 `.fvm/flutter_sdk/bin/flutter test --no-pub tool/break_ui/render_test.dart`，打开 `build/break-ui/index.html`。非 macOS 请用 `UI_FONT` 指向可读的中文字体。上方选择组件、环境，底部切换 Demo data / Worst case / Empty / One / 1,000 rows / Partial。地址片段保留选择。画廊展示真实截图，无法点击图中的应用按钮。只有列表长度受 Empty、One 和千行档控制，单个弹窗按适用字段变化。每次采集覆盖本地截图和 `results.json`，不会进入发布包。

## 数据边界

| 场景 | 来源和字段 | 类型及可选性 | 已核实的限制和输入 |
|---|---|---|---|
| 推荐、热门、片尾、投稿、投币 | RcmdVideoItemModel / HotVideoItemModel / SpaceArchiveItem / CoinLikeArcItem 的 title、owner、stat、duration、pubdate、history、rcmdReason | 文本、秒数、计数；作者名、历史和推荐理由可缺 | 未找到统一上限。13 小时、时间戳 0、进度 142/100 和 0/0、12345678 播放、128456 弹幕 |
| 搜索、直播、提及、关注、私信 | SearchUserItemModel、LiveSearchUserItemModel、CardLiveItem、MentionItem、FollowItemModel、Session 的昵称、头像、等级、认证、分区、直播状态、签名、消息、未读数 | 可空字符串和整数，头像图层可为空列表 | 未找到统一上限。单字、越南文、阿拉伯文、组合 emoji、复姓、同名、缺图、空头像层、1284 条未读 |
| 专栏搜索、收藏专栏、空间专栏、收藏夹、订阅 | SearchArticleItemModel、FavArticleItemModel、SpaceArticleItem、SpaceFavItemModel、SubItemModel 的标题片段、封面、作者、日期、浏览、评论、点赞、数量 | 标题片段列表必填，其余因模型而异，可缺 | 未找到统一上限。测试有无封面、长作者名、缺统计、缺 upper、1284 条内容 |
| 音频、漫画、课程、番剧、历史 | SpaceAudioItem、SpaceArchiveItem、SpaceCheeseItem、PgcIndexItem、HistoryItemModel 的时间、分类、更新状态、徽标、分集、播放进度 | 字符串、数值多可空，课程时间为字符串 | 未找到统一上限。空时间、秒与毫秒、1284 话、已看完 -1、缺分集数 |
| 会员商品 | SpaceShopItem 的 title、cover、netPrice、benefitInfos、itemSourceName | 可空文本、价格对象和优惠列表 | 未找到上限。券后 ¥12999.00、满 1000 减 100、缺货币符号 |
| 下载管理、排序 | DownloadFolderCard 的 title、count、entry、trailing | 字符串和整数必填，封面来源、操作可缺 | 输入上限 30 字（`lib/pages/download/widgets/folder_dialog.dart:21`）。测试 28 字中文混排、0/1/98/1284 个视频、有无双按钮 |
| 搜索、话题、评论、屏蔽词 | SearchText.text、TopicItem.name/view/discuss、ReplyControl.cardLabels、ListEditorDialog.initialItems | 文本、整数、可空列表内容或空集合 | 组件未找到统一长度限制。长域名、换行、空白、标记文字、四个标签、0/1/12/1000 项 |
| 卡片宽度、更新、登录 | DualSliderDialog 两个值和说明、UpdateDialog 版本与正文、LoginQrDisplay 状态和 HttpError 消息 | 两个 double，文本，加载/成功/失败状态，错误描述可缺 | 150–500 dp，35 个分段；正文未找到上限。长更新说明、长网址、加载与失效二维码 |

## 发现与建议

默认条件为 320 宽、中文、100% 字号、Worst case。Partial 是模型允许的缺字段输入，未验证线上一定会收到。路径以 lib/ 为起点。

| # | 严重性 | 字段与触发值 | 实测表现 | 修改位置和建议 |
|---|---|---|---|---|
| 1 | Broken | 用户搜索，Demo 的“小明” | 390 宽也整行空白。外层 Row 给 Column 无限宽，里面的 Flexible 无法布局 | `pages/search_panel/user/widgets/item.dart:42` 用 Expanded 约束文字列，保留等级图标，再验证 66 高下认证文字 |
| 2 | Broken | 下载管理，长文件夹名、1284 项 | 底部越界 24，英文 58，普通“旅行”也越界 4。160% 下排序页也越界 34 | `pages/download/widgets/folder_card.dart:46` 窄屏缩小封面，管理操作合并为菜单，行高随文字调整 |
| 3 | Broken | 卡片宽度设置，780×320、160% | 两种数据都越界 53，第二个滑块与取消、确定重叠 | `pages/setting/widgets/dual_slider_dialog.dart:56` 让标题和内容可滚动，按钮单独固定 |
| 4 | Broken | 私信，头像图层为空 | 读取 first 抛出 Bad state: No element | `pages/whisper/widgets/item.dart:71` 用 firstOrNull，缺图走默认头像 |
| 5 | Broken | 投稿，进度 0、时长 0 | 绘制矩形收到 NaN，构建期 try 捕获不到绘制错误 | `pages/member_video/widgets/video_card_h_member_video.dart:145` 时长大于零才计算并限制比例 |
| 6 | Broken | 课程，ctime 为空串 | int.parse 抛 FormatException | `pages/member_cheese/widgets/item.dart:41` 用 tryParse，解析失败省略日期 |
| 7 | Broken | 普通用户搜索，缺等级 | 空值断言失败 | `pages/search_panel/user/widgets/item.dart:73` 有等级才绘制图标 |
| 8 | Broken | 直播用户，缺昵称 | 空值断言失败 | `pages/live_search/widgets/live_search_user.dart:41` 优先显示房间号，缺失再显示匿名占位 |
| 9 | Broken | 动态提及，缺昵称 | 空值断言失败 | `pages/dynamics_mention/widgets/item.dart:33` 回退到 UID，保留选择框 |
| 10 | Broken | 关注列表，缺 uname | 空值断言失败 | `pages/follow/widgets/follow_item.dart:86` 先解析展示名，选择回调也复用安全值 |
| 11 | Broken | 订阅，缺 upper | 作者行空值断言失败 | `pages/subscription/widgets/item.dart:89` 无作者时省略整行 |
| 12 | Broken | 历史，缺 videos | 计算标题行数时空值断言失败 | `pages/history/widgets/item.dart:186` 未知分集数按单集布局 |
| 13 | Broken | 首页，12345678 播放、128456 弹幕 | 统计和日期越界 35，160% 达 111 | `common/widgets/video_card/video_card_v.dart:269` 按宽度把日期移到次行，保留完整数字 |
| 14 | Broken | 热门，同组统计、160% | 右侧越界 49 | `common/widgets/video_card/video_card_h.dart:243` 复用已有自适应元数据布局 |
| 15 | Broken | 投稿，同组统计、160% | 右侧越界 49 | `pages/member_video/widgets/video_card_h_member_video.dart:249` 统计行按可用宽度换行或减少次要指标 |
| 16 | Broken | 投币，同组统计及日期 | 越界 34 | `pages/member_coin_arc/widgets/item.dart:112` 日期独占一行或窄卡隐藏日期 |
| 17 | Broken | 直播搜索，Aleksandra Wiśniewska-Kowalczyk 正在直播 | 右侧越界 41，直播标记消失 | `pages/live_search/widgets/live_search_user.dart:34` 限制文字列和昵称宽度，状态保留，行高适配字号 |
| 18 | Broken | 直播推荐，英雄联盟赛事、1284.5万人看过 | 右侧越界 20 | `pages/live/widgets/live_item_app.dart:211` 分区可缩短，观看量优先完整显示 |
| 19 | Broken | 带封面专栏搜索，长统计 | 右侧越界 21，英文 71 | `pages/search_panel/article/widgets/item.dart:87` 使用项目计数格式，宽度不足时分行 |
| 20 | Broken | 收藏专栏，128456 赞、日期 | 右侧越界 22，日期碰到删除区域 | `pages/fav/article/widget/item.dart:86` 为删除按钮留位，日期和点赞分行 |
| 21 | Broken | 会员购，券后价与满减 | 超出商品卡 31 | `pages/member_shop/widgets/item.dart:64` 价格不拆，优惠另起一行 |
| 22 | Broken | 空间收藏夹，长创建者名、1284 项 | 底部越界 25 | `pages/member_favorite/widget/item.dart:100` 创建者与统计分行，创建者可省略并提供全文 |
| 23 | Broken | 空间漫画，长标题、分类、更新状态 | 底部越界 24 | `pages/member_comic/widgets/item.dart:62` 为标题分配剩余高度，分类可折叠 |
| 24 | Broken | 空间音频，长标题、160% | 底部越界 24 | `pages/member_audio/widgets/item.dart:61` 标题使用剩余空间，随字号提高网格行高 |
| 25 | Broken | 空间课程，长标题、更新进度、160% | 底部越界 84 | `pages/member_cheese/widgets/item.dart:22` 日期与状态按优先级排列，放大时增加行高 |
| 26 | Broken | 商品缺币种 | 显示 null39.90，金额含义不清 | `pages/member_shop/widgets/item.dart:79` 只拼接有效字段，未知币种不自行猜测 |
| 27 | Broken | 历史，160% 字号、多集番剧 | 普通数据也越界 51，压力数据最多 82 | `pages/history/widgets/item.dart:175` 标题和集名共享剩余空间，日期移到弹性区域 |
| 28 | Broken | 订阅，200% 字号、1284 项 | 超出应用当前字号上限时底部越界 16 | `pages/subscription/widgets/item.dart:75` 让数量与作者区随字号增高，预留菜单空间 |
| 29 | Ugly | 首页缺作者 | 作者显示 null | `common/widgets/video_card/video_card_v.dart:237` 使用作者占位或省略 |
| 30 | Ugly | 空间专栏无发布时间 | 显示 null | `pages/member_article/widget/item.dart:78` 条件绘制时间 |
| 31 | Ugly | 空间收藏夹无 upper | 显示“创建者: null” | `pages/member_favorite/widget/item.dart:118` 缺创建者时仅显示统计 |
| 32 | Ugly | 专栏搜索无统计 | 显示 null浏览、null评论 | `pages/search_panel/article/widgets/item.dart:89` 过滤缺失项再拼接分隔符 |
| 33 | Ugly | 收藏专栏无日期 | 显示“· null” | `pages/fav/article/widget/item.dart:93` 日期和分隔符同时隐藏 |
| 34 | Ugly | 直播推荐缺标题、主播、分区 | 三处直接显示 null | `pages/live/widgets/live_item_app.dart:177,184,215` 标题给占位，其他字段按需显示 |
| 35 | Ugly | 投币记录缺标题 | 显示 null | `pages/member_coin_arc/widgets/item.dart:107` 回退到视频标识或不可用提示 |
| 36 | Fragile | 屏蔽词，1000 项 | 首屏正常，但初始化一次创建 1000 个编辑控制器，未测得卡顿 | `pages/setting/widgets/list_editor_dialog.dart:53` 先测打开延时，必要时仅为活动行创建控制器并单独保存草稿 |

## 需要选择的处理方式

- 下载管理建议优先保留文件夹名，窄屏把重命名和删除放到同一个菜单。若必须一键操作，可以改为封面下方的独立操作行。
- 视频卡片建议优先保留播放量，日期移行。若必须保持行高，次要指标在详情页完整提供。商品价格应完整显示，优惠允许换行。
- 缺作者时，有 ID 就保留可识别的 ID，没有 ID 就省略署名。缺失计数建议隐藏，避免把未知值当成零。
- 屏蔽词已经采用列表按需渲染。建议先测量控制器初始化成本，再决定是否改动，不必为此引入分页。

## 本轮表现稳定的部分

番剧索引、登录错误、扫码登录、动态话题、搜索标签、评论标签、片尾推荐、屏蔽词编辑和更新提示在 60 组输入中均未触发采集器告警。抽查中长评论标签可以换行，点赞仍留在右侧，缺图的直播用户仍有圆形占位，更新说明保留操作区。千行档只验证构建和首屏，不代表快速滚动流畅。

建议先处理 #1–#12，然后针对卡片布局选择信息优先级。修复后重新生成画廊，对照 Demo data 和原失败组合，同时检查 `results.json`。
