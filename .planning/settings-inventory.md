# 配置迁移清单与页面归属

配合[配置系统重构方案](settings-schema.md)使用。基线为 `8d03fa73c`。这是迁移核对表，落地后以声明源为准，不长期手工维护第二份注册表。

- 根据 `lib/utils/storage_key.dart` 的**存储字符串**核对了 384 个 setting 键、6 个 video 键、16 个 localCache 键。下表省略 setting 前缀，保留历史拼写。另列 11 个源码、预设、兼容逻辑或安全存储中的地址。417 个地址包括缓存和历史别名，不能当作开关数量。
- 每个地址只列一次，表示主归属。一个地址可包含整棵对象树，也可只给关联控件保留内部状态。跨页访问用引用。表中顺序给出初始编排，字段展示顺序以常用操作在前、依赖项紧随主项为原则。
- **直显**为本页可操作行，**展开**为本页内折叠的小组，**子页**可继续嵌套，**专页**保留预览、排序或领域操作。标记针对该组的入口，专页里仍用同一批字段。下表按完整平台能力设计，某端无可见内容时隐藏空组。
- **内部**只登记为状态或迁移规则，**另管**记录排除理由。密钥只显示配置状态与更换、移除操作。路径、账号关联的 ID、设备状态和授权的备份策略须逐项核对，不能由所在页面推断。

## 外观与导航

| 分组 | 初始呈现 | 存储地址 |
| --- | --- | --- |
| 主题与颜色 | 直显 | `themeMode`、`isPureBlackTheme`、`dynamicColor`、`customColor`、`schemeVariant`、`reduceLuxColor`、`enableGradientBg` |
| 字号与字体 | 专页 | `textScale`、`appFontWeightV2`、`appFont`、`cjkFontFamily`、`latinFontFamily`、`customAppFont`、`customAppFontNames`、`customFontName`、`customFontFamily`、`customFontPath` |
| 首页与导航栏 | 子页 | `defaultHomePage`、`mainTabBarView`、`tabBarSort`、`navBarSort`、`hideSearchBar`、`hideTabBar`、`barHideType`、`floatingNavBar`、`floatingNavBarStyle`、`alwaysBottomNav`、`enableMYBar`、`showRefreshFAB` |
| 侧栏与平板 | 展开 | `useSideBar`、`autoSideBar`、`sideBarThreshold`、`hideSideBarLabel`、`optTabletNav` |
| 卡片与个人页 | 子页 | `smallCardWidth`、`recommendCardWidth`、`mineTabs`、`mineCardSort`、`memberTab`、`showMemberShop`、`followOrderType` |
| 动画与操作反馈 | 子页 | `pageTransition`、`springDescription`、`refreshDisplacement`、`enableCurrentPageRefresh`、`defaultToastOp`、`feedBackEnable` |

## 首页、动态与搜索

| 分组 | 初始呈现 | 存储地址 |
| --- | --- | --- |
| 推荐来源与加载 | 直显 | `rcmdSources`、`rcmdLoadLimit`、`enableSaveLastData`、`savedRcmdTip`、`showRcmdReason`、`showHotRcmd` |
| 推荐过滤 | 子页 | `minDurationForRcmd`、`minPlayForRcmd`、`minLikeRatioForRecommend`、`removeBlockedRcmd`、`exemptFilterForFollowed`、`banWordForRecommend`、`banWordForRecommendUpName`、`banWordForZone`、`localCache.recommendBlockedMids` |
| 过滤适用范围 | 展开 | `applyFilterToRelatedVideos`、`applyFilterToHotVideos`、`applyFilterToRankVideos`、`applyFilterToSearch` |
| 动态列表 | 子页 | `defaultDynamicType`、`dynamicsWaterfallFlow`、`dynamicDetailRatio`、`upPanelPosition`、`dynamicsShowAllFollowedUp`、`dynamicsShowSelfUp`、`expandDynLivePanel`、`showDynInteraction`、`showDynDecorate`、`showDynActionBar`、`showDynDispute` |
| 动态过滤 | 子页 | `antiGoodsDyn`、`removeBlockedDyn`、`removeOnlyFansVideoDyn`、`removeDynVideoDyn`、`banWordForDyn`、`localCache.dynamicsBlockedMids` |
| 搜索 | 直显 | `enableHotKey`、`enableSearchRcmd`、`enableSearchWord`、`searchSuggestion`、`recordSearchHistory` |
| 图片与预览 | 直显 | `defaultPicQa`、`previewQuality`、`enableLivePhoto`、`enableImgMenu`、`enableEmoteTooltip` |
| 收藏与追番 | 展开 | `enableQuickFav`、`quickFavId`、`coinWithLike`、`enablePlayAll`、`showPgcTimeline` |

## 播放器

| 分组 | 初始呈现 | 存储地址 |
| --- | --- | --- |
| 自动播放与续播 | 直显 | `autoPlayEnable`、`autoPlayWifiOnly`、`continuePlayingPart`、`reverseFromFirst`、`pgcSkipType`、`video.playRepeat`、`audioPlayMode`、`tempPlayerConf` |
| Shorts | 直显 | `autoShortsMode`、`shortsBackgroundMode` |
| 倍速与按作者记忆 | 专页 | `video.playSpeedDefault`、`video.longPressSpeedDefault`、`video.speedsList`、`video.authorPlaySpeeds`、`enableAutoLongPressSpeed`、`enableLongPressSpeedLock` |
| 进度与手势 | 子页 | `useRelativeSlide`、`sliderOffset`、`enableQuickDouble`、`fastForBackwardDuration`、`doubleTapBackwardDuration`、`doubleTapForwardDuration`、`doubleTapBackwardZone`、`doubleTapForwardZone`、`enableTwoFingerTapPause`、`enableSlideVolumeBrightness`、`enableScrollVolume`、`enableSlideFS`、`enablePinchRotate`、`enableShrinkVideoSize`、`fullScreenGestureReverse` |
| 全屏与旋转 | 子页 | `fullScreenMode`、`horizontalScreen`、`angleDegrees`、`enableAutoEnter`、`enableAutoExit`、`lockFsRotation` |
| 全屏控件 | 专页 | `fullscreenLayout`、`showFSActionItem`、`showFsLockBtn`、`showFsLockBtnRight`、`showFsScreenshotBtn`、`showBatteryLevel`、`enableOnlineTotal`、`enableDmCount` |
| 控制栏与进度条 | 子页 | `btmProgressBehavior`、`enableLongShowControl`、`showControlsOnManualEpisodeChange`、`showSeekPreview`、`showViewPoints`、`showViewPointsOverlay`、`showCacheBtn`、`showDmChart`、`dmChartSource` |
| 视频详情与分栏 | 子页 | `showRelatedVideo`、`showVideoReply`、`showBangumiReply`、`alwaysExapndIntroPanel`、`exapndIntroPanelH`、`horizontalSeasonPanel`、`horizontalMemberPage`、`horizontalPreview`、`showArgueMsg`、`enableVerticalExpand`、`darkVideoPage`、`videoPaneRatio` |
| 后台与画中画 | 子页 | `autoPiP`、`enableInAppPip`、`enableInAppPipToSystemPip`、`enableBackgroundPlay`、`continuePlayInBackground`、`autoAudioOnlyInBackground`、`pauseOnMinimize` |
| 片段跳过 | 专页 | `enableSponsorBlock`、`blockSettings`、`blockLimit`、`blockColor`、`blockUserID`、`blockToast`、`blockServer`、`blockSkipWhenSeekIntoSegment`、`blockTrack` |

## 画质与声音

| 分组 | 初始呈现 | 存储地址 |
| --- | --- | --- |
| 默认清晰度 | 直显 | `defaultVideoQa`、`defaultVideoQaCellular`、`defaultVideoQaHalfScreen`、`blockedVideoQualities`、`p1080` |
| 解码与缓冲 | 子页 | `preferCodecs`、`preferCodecsCellular`、`enableHA`、`hardwareDecoding`、`videoSync`、`autosync`、`bufferSize`、`bufferSec`、`preInitPlayer` |
| 画面与亮度 | 子页 | `video.cacheVideoFit`、`superResolutionType`、`videoBrightness`、`videoContrast`、`videoSaturation`、`videoGamma`、`videoHue`、`setSystemBrightness` |
| 音质与输出 | 展开 | `defaultAudioQa`、`defaultAudioQaCellular`、`audioOutput`、`mixWithOthers`、`audioDelayMs` |
| 音量 | 子页 | `playerVolume`、`maxVolume`、`enableAppVolume`、`appVolume`、`enableVolumeBoost`、`desktopVolume` |
| 响度均衡 | 专页 | `audioNormalization`、`lastEnabledAudioNormalization`、`fallbackNormalization`、`loudnessTarget`、`loudnessStrength`、`showPlayerLoudnessBtn` |

## 弹幕与字幕

| 分组 | 初始呈现 | 存储地址 |
| --- | --- | --- |
| 弹幕显示 | 直显 | `enableShowDanmaku`、`enableDanmakuMask`、`pipNoDanmaku`、`showVipDanmaku`、`fullDanmaku`、`enableTapDm`、`danmakuShowArea`、`danmakuOpacity` |
| 字体与描边 | 子页 | `danmakuFontScale`、`danmakuFontScaleFS`、`danmakuLineHeight`、`strokeWidth`、`fontWeight`、`danmakuFontSyncMode`、`enableCustomDanmakuFont`、`customDanmakuFontPath`、`customDanmakuFontFamily`、`customDanmakuFontName` |
| 速度与密度 | 展开 | `danmakuDuration`、`danmakuStaticDuration`、`danmakuMassiveMode`、`danmakuFixedV`、`danmakuStatic2Scroll` |
| 过滤与屏蔽 | 子页 | `danmakuWeight`、`danmakuFilterEnabled`、`danmakuBlockType`、`localCache.danmakuFilterRules` |
| 合并规则 | 子页 | `mergeDanmaku`、`mergeDanmakuWindowSeconds`、`mergeDanmakuMaxDistance`、`mergeDanmakuMaxCosine`、`mergeDanmakuRepresentativePercent`、`mergeDanmakuUsePinyin`、`mergeDanmakuCrossMode`、`mergeDanmakuSkipSubtitle`、`mergeDanmakuSkipAdvanced`、`mergeDanmakuSkipBottom`、`mergeDanmakuMarkPosition`、`mergeDanmakuMarkThreshold` |
| 高能放大 | 展开 | `danmakuEnlarge`、`danmakuEnlargeThreshold`、`danmakuEnlargeLogBase` |
| 字幕选择与位置 | 展开 | `subtitlePreferenceV2`、`enableDragSubtitle`、`subtitlePaddingH`、`subtitlePaddingB` |
| 主字幕样式 | 展开 | `subtitleBgOpaticy`、`subtitleStrokeWidth`、`subtitleFontScale`、`subtitleFontScaleFS`、`subtitleFontWeight` |
| 副字幕样式 | 子页 | `subtitleSecondaryBgOpacity`、`subtitleSecondaryStrokeWidth`、`subtitleSecondaryFontScale`、`subtitleSecondaryFontScaleFS`、`subtitleSecondaryFontWeight`、`subtitleSecondarySpacing` |

## 直播

| 分组 | 初始呈现 | 存储地址 |
| --- | --- | --- |
| 直播流与画质 | 直显 | `liveQuality`、`liveQualityCellular`、`liveStream`、`liveCdnUrl`、`liveBufferSize`、`liveBufferSec` |
| 直播互动 | 直显 | `enableShowLiveDanmaku`、`autoWearMedal`、`superChatType`、`superChatTimeType` |
| 全屏醒目留言 | 专页 | `enableFullScreenSC`、`fullScreenSCWidth`、`fullScreenSCOpacity`、`fullScreenSCScale` |

## 评论与消息

| 分组 | 初始呈现 | 存储地址 |
| --- | --- | --- |
| 评论阅读 | 子页 | `defaultShowComment`、`replySortType`、`reply2SortType`、`replyLengthLimit`、`foldDepth`、`showMedal`、`enableWordRe`、`swapReplyLikeDislike`、`slideDismissReplyPage` |
| 评论过滤 | 子页 | `antiGoodsReply`、`replyMinLevel`、`banWordForReply`、`banWordForReplyUpName`、`filterIntro`、`blockAtOnlyReply`、`blockReplyAtCount`、`localCache.replyBlockedMids` |
| 保留例外 | 展开 | `keepUpOwnerReply`、`keepUpTopReply`、`keepUpLikeReply`、`keepUpReplyReply` |
| AI 评论过滤 | 专页 | `aiReplyFilter` |
| 消息与角标 | 子页 | `disableLikeMsg`、`msgBadgeMode`、`msgUnReadTypeV2`、`dynamicBadgeMode`、`checkDynamic`、`dynamicPeriod` |

## 阅读与 AI

| 分组 | 初始呈现 | 存储地址 |
| --- | --- | --- |
| 文章排版 | 专页 | `articleReadingSettings` |
| 朗读与语音服务 | 专页 | `articleSpeechSettings`、`secure.articleSpeechSettings.qwenKey`、`articleSpeechCacheLimitMb` |
| 视频总结与对话 | 直显 | `enableAi`、`enableAiChat`、`aiAutoScroll`、`aiReasoningEffort`、`aiPromptTemplates` |
| 模型与服务商 | 专页 | `aiApiProfiles`、`aiApiUrl`、`aiApiKey`、`aiModel` |

## 账号与隐私

| 分组 | 初始呈现 | 存储地址 |
| --- | --- | --- |
| 黑白名单与备注 | 专页 | `localCache.blackMids`、`localCache.whitelistMids`、`localCache.remarkMids`、`remarkReplaceName` |
| 历史与本地记录 | 直显 | `localCache.historyPause`、`saveReply` |
| 发布与互动保护 | 直显 | `enableCommAntifraud`、`biliSendCommAntifraud`、`enableCreateDynAntifraud` |

## 网络与内容源

| 分组 | 初始呈现 | 存储地址 |
| --- | --- | --- |
| 连接与重试 | 展开 | `enableHttp2`、`retryCount`、`retryDelay`、`badCertificateCallback` |
| 系统代理 | 直显 | `enableSystemProxy`、`systemProxyHost`、`systemProxyPort` |
| CDN 与线路 | 子页 | `CDNService`、`customCDNUrl`、`disableAudioCDN`、`cdnSpeedTest`、`localCache.cdnNodeRegion`、`enableThreadRipper`、`threadRipperBlockPcdn` |
| 地区与漫游 | 专页 | `bangumiRoamingEnabled`、`bangumiRegionServers`、`bangumiUpos`、`bangumiUposForAll`、`bangumiAppUrl`、`bangumiAppAuth`、`bangumiAppArea`、`bangumiSearchUrl`、`bangumiRoamingUrl` |
| 自定义规则 | 专页 | `customRules` |

## 下载、存储与备份

| 分组 | 初始呈现 | 存储地址 |
| --- | --- | --- |
| 下载与保存 | 子页 | `downloadPath`、`cachePlayInfo`、`imageSavePath`、`silentDownImg`、`enableDocProvider` |
| 缓存管理 | 直显 | `maxCacheSize` |
| 备份与 WebDAV | 专页 | `webdavUri`、`webdavUsername`、`webdavPassword`、`webdavDirectory` |

## 系统与高级

| 分组 | 初始呈现 | 存储地址 |
| --- | --- | --- |
| 窗口与显示 | 子页 | `minimizeOnExit`、`showWindowTitleBar`、`showTrayIcon`、`uiScale`、`displayMode`、`removeSafeArea` |
| 返回与输入 | 子页 | `enableSwipeBack`、`enablePredictiveBack`、`directExitOnBack`、`enableAndroidRouteRestore`、`touchSlopH`、`keyboardControl` |
| 链接处理 | 直显 | `openInBrowser` |
| 更新与诊断 | 直显 | `autoUpdate`、`enableLog` |

## 内部状态、缓存及迁移

| 分组 | 初始呈现 | 存储地址 |
| --- | --- | --- |
| 窗口恢复 | 内部 | `windowSize`、`windowPosition`、`isWindowMaximized` |
| 更新与首次使用 | 内部 | `skipVersion`、`updateCheckTag`、`updateCheckLocalVersionCode`、`updateCheckRemoteVersionCode`、`kazumiBuiltinTried` |
| 设备与缓存 | 内部 | `buvid`、`articleSpeechQwenCatalog`、`articleSpeechMicrosoftDemoCatalog`、`aiModelListCache`、`aiModelListCacheTime`、`localCache.mixinKey`、`localCache.timeStamp`、`localCache.cdnNodeList`、`localCache.cdnNodeListTime` |
| 旧键与预设残留 | 内部 | `appRcmd`、`rcmdMode`、`rcmdSource`、`appFontWeight`、`replyReplySortType`、`autoClearCache`、`forceInAppLinks`、`localCache.buvid` |
| 业务数据另管 | 另管 | `localCache.lastLocalPlayed`、`localCache.downloadFolders`、`localCache.downloadCollections` |

## 容易遗漏的入口与例外

- `enableSwipeBack`、`alwaysBottomNav` 是直接使用的字符串。`articleSpeechSettings` 和安全存储同名，朗读引擎、语速和预取段数可以备份，千问凭据不随行。`aiReplyFilter` 里的规则顺序与内容源的 `customRules` 属于不同对象。
- `lastEnabledAudioNormalization` 跟随响度设置维护，`bangumiAppAuth` 只能经授权流程改变，`blockUserID` 的生成移出普通读取。窗口尺寸与位置由窗口控制器写入，提供「重置窗口布局」，不展示原始数组。
- `forceInAppLinks` 仅查到常量和兼容过滤，`autoClearCache` 仅查到推荐预设。两项先登记兼容用途，确认行为之前不展示无效开关。`fontWeight` 在本应用表示弹幕字重，在部分外部备份还表示应用字重，按来源处理。
- `localCache.danmakuFilterRules` 需区分本地规则与服务端同步结果，编辑和同步由弹幕规则服务处理。历史暂停、空间隐私、消息免打扰等涉及服务端的操作由对应服务执行。导入本地快照不得改远端状态。
- `dynamicUpRead:<账号>`、`playbackDiagnostics`、下载目录内的条目与归组、已播放位置、搜索及回复记录、弹幕归档、AI 反馈样本与单条放行记录属于业务数据。管理、清理或导出通过按钮进入对应服务。账号与 Codex 会话同理，只暴露状态和授权操作。
- 启动时盘点旧值只收集地址及类型，动态地址归一为模式，禁止记录账号和原值。发现新地址先判断是偏好、状态、别名还是业务数据，新增偏好必须补入声明、编辑入口与备份测试。
