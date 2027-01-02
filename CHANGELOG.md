**请谨慎更新，当前版本为预发布版本，可能包含未完成的功能或兼容性问题**

# [2.6.0-next.2](https://github.com/wenxig/pilinarafuture/compare/2.6.0-next.1...2.6.0-next.2) (2027-01-02)

### Features

* **replies:** 接入七档本地正文模型并移除 AI 昵称判定 ([fc86a6d](https://github.com/wenxig/pilinarafuture/commit/fc86a6da477e0e3c1a1ddedddb80bd24f0dc52d0))
* **replies:** 更换默认模型 ([4101e98](https://github.com/wenxig/pilinarafuture/commit/4101e985fdd9a01395ecb2cda9b8cf38881eb72d))

# [2.5.0](https://github.com/wenxig/pilinarafuture/compare/2.4.0...2.5.0) (2026-12-31)

### Bug Fixes

* **a11y:** 支持键盘激活菜单和音量并默认跟随系统字号 ([e9ba679](https://github.com/wenxig/pilinarafuture/commit/e9ba6790feae044fe7c45819ff94c47152ddb357))
* **ai:** 清空对话与删除自定义模板前统一确认 ([454e700](https://github.com/wenxig/pilinarafuture/commit/454e7002dcd84456536a75f0326a0db6aa32b743))
* **ci:** 对齐 Web 图片缓存依赖并消除图库加载组件重名 ([dfaaa04](https://github.com/wenxig/pilinarafuture/commit/dfaaa04cc9ff8b1b55cb513131a00d1140b8291a))
* **danmaku:** 允许双行大表情与相邻轨道弹幕重叠 ([bf3ca72](https://github.com/wenxig/pilinarafuture/commit/bf3ca7260137ca831f9b80e186c0c080a796ba9b))
* **danmaku:** 分行显示投票结果以避免大字号挤掉题目和选项 ([d2df3dd](https://github.com/wenxig/pilinarafuture/commit/d2df3dd331ad3f036c41bd2df1bb892fc1997805))
* **danmaku:** 将投票卡片基础宽度调整为 150 ([51ba261](https://github.com/wenxig/pilinarafuture/commit/51ba2610961f7fd3458b767f21c0b922713568a9))
* **danmaku:** 放大投票和打分弹幕并收窄投票卡片 ([d32151f](https://github.com/wenxig/pilinarafuture/commit/d32151fdbbc011221b1c14b456d04c969318c908))
* **danmaku:** 解析全弹幕下载响应前先解压 gzip 和 Brotli ([19eb325](https://github.com/wenxig/pilinarafuture/commit/19eb325c56ba799388a383a7da08db3c61a58630))
* **danmaku:** 默认同行显示投票统计并仅在空间不足时分行 ([a2bcaf1](https://github.com/wenxig/pilinarafuture/commit/a2bcaf16e5c516da315f0a86da9a35764ae2eaf6))
* **dynamics:** 统一全部动态按钮与底栏的图标和选中状态 ([43c7419](https://github.com/wenxig/pilinarafuture/commit/43c74196d6631c45ed2f3662f3406215b4818308))
* **i18n:** 精简互动弹幕大小倍率设置标题 ([5674496](https://github.com/wenxig/pilinarafuture/commit/56744968e7c18ff61c7bd3302bb890e6d731da90))
* **live:** 离开房间时提交待发点赞并适配减弱动态 ([3944244](https://github.com/wenxig/pilinarafuture/commit/394424449df7cc9230469a2d051dea6dacacb3b2))
* **member:** 支持从头像、个人资料和标签栏下拉进入收藏馆 ([d4fd075](https://github.com/wenxig/pilinarafuture/commit/d4fd075112b8da93f6be53fcfef00eb37a81234d))
* **member:** 根据回拉速度取消收藏馆下拉进入 ([c040ce7](https://github.com/wenxig/pilinarafuture/commit/c040ce7b3a7841ec4b2c59255241a55b1e25e93a))
* **member:** 限制个人空间下拉刷新手势的起始区域 ([f0dfe47](https://github.com/wenxig/pilinarafuture/commit/f0dfe47b18c9627877a25534141bd87116e0f961))
* **motion:** 为评论交互和共用界面过渡补齐非线性缓动 ([66ea66e](https://github.com/wenxig/pilinarafuture/commit/66ea66e0c71e02475f470d7cbbd792384ead7ec4))
* **player:** 为控制栏轻触显隐留出双击间隔并放缓动效收尾 ([06f5e73](https://github.com/wenxig/pilinarafuture/commit/06f5e73554868b28fe02cbf37d672b05d7a471ca))
* **player:** 修复线程撕裂者屏蔽 PCDN 后部分分 P 持续加载的问题 ([09e8487](https://github.com/wenxig/pilinarafuture/commit/09e8487da566a2255ebe2c88ec7b6ee3de975c8c))
* **player:** 全屏和非全屏轻触抬手即切换控制栏显隐 ([331b0a3](https://github.com/wenxig/pilinarafuture/commit/331b0a33bba5dff88ccb8e5dc600aa197d6bd045))
* **player:** 全屏轻触抬手即显示控制栏并保留双击手势 ([7dcadd7](https://github.com/wenxig/pilinarafuture/commit/7dcadd7f3f0244609282fbf5f95bbb277ad76edb))
* **player:** 取消横拖时撤销预览并保持小窗捏合焦点 ([d9d04da](https://github.com/wenxig/pilinarafuture/commit/d9d04dab67e6e20acf480f0296d1fbb00fc3d283))
* **player:** 同步桌面进度预览和底栏的高度与间距 ([0c43678](https://github.com/wenxig/pilinarafuture/commit/0c436783625a7ee7d133940d3511ef63bb721fe2))
* **player:** 将更多设置的横向快捷操作移至顶部并添加分割线 ([98bf1dc](https://github.com/wenxig/pilinarafuture/commit/98bf1dcc47007ee4680a8e4572c1bbed5efc14df))
* **player:** 扩大播放、上下集和全屏按钮的点击区域 ([058605d](https://github.com/wenxig/pilinarafuture/commit/058605d2479cb8af7fab861bdbeebe8c62f3d023))
* **player:** 按全屏右侧按钮和相关视频入口位置为网速留白 ([f3090da](https://github.com/wenxig/pilinarafuture/commit/f3090da4836e9185d50934a6e28f34ef6af32c64))
* **player:** 统一结束页与详情页的三连图标及交互逻辑 ([d2ffd70](https://github.com/wenxig/pilinarafuture/commit/d2ffd70599cbf4a5180fe8afd8b0ea9bc96bedb0))
* **player:** 缩小结束页三连图标并保留点击范围 ([cdf9e68](https://github.com/wenxig/pilinarafuture/commit/cdf9e68dfc3919c3ec316c55468c2199e8355cdd))
* **player:** 调节系统亮度时同步更新 Android 播放窗口 ([02ec949](https://github.com/wenxig/pilinarafuture/commit/02ec949bcbb3cb4351612845da2f0fac3fbb0739))
* **publish:** 退出动态编辑和转发前确认放弃修改 ([f5053c9](https://github.com/wenxig/pilinarafuture/commit/f5053c9937d36cafa9c34689f12a483b8c818a91))
* **releaser:** 晋级正式版前仅校验预览版的 Android 包 ([1204943](https://github.com/wenxig/pilinarafuture/commit/1204943ec1c814561b84b81839d2ed1c21aba532))
* **reply:** 恢复楼中楼预览原有背景色 ([8c67143](https://github.com/wenxig/pilinarafuture/commit/8c671439c8e4ebddb6edae9a059f468f4760def3))
* **reply:** 按评论 ID 去除分页加载时的重复评论 ([8bc1778](https://github.com/wenxig/pilinarafuture/commit/8bc17786b4578ebee09a3f1266b28f8d26d62a5d))
* **reply:** 楼中楼预览优先显示被回复的评论 ([39cc4f1](https://github.com/wenxig/pilinarafuture/commit/39cc4f1eb833824068d5d169f28d93d40906094c))
* **search:** 清理旧词建议并让手动加载绕过自动节流 ([c283edb](https://github.com/wenxig/pilinarafuture/commit/c283edb61af59d01394128e7fbb5142b4e598914))
* **search:** 让输入框和搜索正文跟随路由进度展开与收起 ([c2b8d1c](https://github.com/wenxig/pilinarafuture/commit/c2b8d1cdd1a962054c7931a21f570252218336a1))
* **search:** 选择建议后返回时清除原查询列表 ([1aaf7a0](https://github.com/wenxig/pilinarafuture/commit/1aaf7a0bf6457550f4d5ce9f9759d2b827d78c55))
* **settings:** 同步小号转大号的名称和开关方向 ([0517812](https://github.com/wenxig/pilinarafuture/commit/05178128fb59b7e93525797e818ee9c1e66c3bfb))
* **shorts:** 分离关注热区并补齐进度语义与连击反馈 ([cf02279](https://github.com/wenxig/pilinarafuture/commit/cf0227919b6aa3394502502fa94058ee4ee03fc9))
* **sort:** 保存期间阻止重复提交和继续重排 ([a61368c](https://github.com/wenxig/pilinarafuture/commit/a61368c018dc465b8d748f792c3078de53189a96))
* **ui:** 从选集滚动位置读取系统动画偏好 ([3e0e065](https://github.com/wenxig/pilinarafuture/commit/3e0e065ae51e7ebd3d77f70e295b43bc456b329d))
* **ui:** 修复交互审查中的误提交、进度定位与手势衔接问题并移除报告 ([a794227](https://github.com/wenxig/pilinarafuture/commit/a794227dd065168260dbb2c4c37dc31a1e3f7ec9))
* **ui:** 修复窄屏和大字号布局、缺失数据异常并按需创建编辑控制器 ([8014b02](https://github.com/wenxig/pilinarafuture/commit/8014b026d7f0b483e0593aa1a88b916721211b5e))
* **ui:** 运行中开启减少动态效果时结束图库动画和勾选缩放 ([0c83cea](https://github.com/wenxig/pilinarafuture/commit/0c83cea65bb9a83c53bc20eaec6303312125c0d5))
* **update:** 修复暗色模式下更新说明的 Markdown 配色 ([1d6d7b8](https://github.com/wenxig/pilinarafuture/commit/1d6d7b82320a785fa12280322ab2eeb07ce2e631))
* **video:** 修复播放页返回和退回主页时顶部闪烁及转场中断 ([33a247b](https://github.com/wenxig/pilinarafuture/commit/33a247bcaf485c1c5385d08b5b31b42afb435280))
* **webview:** 区分新旧版 B 站桥接返回格式，修复收藏集页面报错 ([75d9c53](https://github.com/wenxig/pilinarafuture/commit/75d9c53c71d1a0dd780aa162de2c5121c1b13cef))
* **webview:** 统一站内 HTTP 请求与网页脚本的安卓客户端标识 ([dddc2a6](https://github.com/wenxig/pilinarafuture/commit/dddc2a6e61dc4c742fbbe6743a8d1abfdd0d8ed9))
* **webview:** 补齐旧版用户状态、分享渠道和容器信息的回调格式 ([91a41d1](https://github.com/wenxig/pilinarafuture/commit/91a41d18e11f1b0b3f88ee67786914665ccf7677))
* **whisper:** 保护发送期间的新输入并显示发送状态 ([f4e5735](https://github.com/wenxig/pilinarafuture/commit/f4e5735ac65c91512dcfea61501ada89db554e85))
* **whisper:** 用编辑版本保护重新输入的相同消息 ([9df043a](https://github.com/wenxig/pilinarafuture/commit/9df043a1a8a91099a10bd8a116b50311c2ee149e))

### Features

* **danmaku:** 为投票、打分和弹幕操作浮层添加淡入缩放动效 ([52903ca](https://github.com/wenxig/pilinarafuture/commit/52903ca23f4af6942c61e0c7fd43f72384d5c5bc))
* **danmaku:** 支持滑动调整投票和打分弹幕大小 ([8e96e7b](https://github.com/wenxig/pilinarafuture/commit/8e96e7b917a327d47957d19b2727e903ff1fe62f))
* **danmaku:** 支持直播图文弹幕与双轨动态装扮表情 ([f754fbb](https://github.com/wenxig/pilinarafuture/commit/f754fbbd688357806f7860a05296283af49f0bbd))
* **i18n:** 新增英语界面并按系统语言偏好加载翻译 ([1776c58](https://github.com/wenxig/pilinarafuture/commit/1776c58b82eac5a6fde061a319f631a0ee4d75d5))
* **live:** 宽屏直播按画面比例分栏并支持拖动收起和侧栏榜单 ([9432867](https://github.com/wenxig/pilinarafuture/commit/9432867cf35b586d88ea7606c8c6d9eeb4e27b00))
* **live:** 重排直播间并加入原生榜单和联播视角切换 ([783f079](https://github.com/wenxig/pilinarafuture/commit/783f079d2eb3297c1b55399cf6ddf75540542803))
* **member:** 下拉头图直接进入收藏馆并缩入精选卡片 ([ebc2ce7](https://github.com/wenxig/pilinarafuture/commit/ebc2ce7d265dc36cd8a5c07278a73fc2c8ad1607))
* **member:** 点击收藏馆自动下拉并衔接卡片过渡 ([e01a807](https://github.com/wenxig/pilinarafuture/commit/e01a807eafdc5ffb1babe6f8c8c2ee796d9cdad1))
* **member:** 重构空间收藏集并支持下拉浏览收藏馆 ([9cc5a2d](https://github.com/wenxig/pilinarafuture/commit/9cc5a2d6a90e9a77f43f06a8050a038707f3c8ea))
* **network:** 支持带认证和远端域名解析的 SOCKS5 代理 ([e4fe8bc](https://github.com/wenxig/pilinarafuture/commit/e4fe8bcfff35366eb15f42cf5abe6d9679ab74ed))
* **network:** 支持系统与自定义代理及全量资源分流 ([20e8690](https://github.com/wenxig/pilinarafuture/commit/20e86908335b944a14e4ff9b6576688f3f0ad845))
* **player:** 为弹幕菜单添加退场动画并让重复点击切换播放控件 ([7d3f76f](https://github.com/wenxig/pilinarafuture/commit/7d3f76f4dfaffd0e895bc4dc5350fd2718e3755a))
* **player:** 优化推荐栏缓动并支持滑至开头继续右拉收起 ([36dccea](https://github.com/wenxig/pilinarafuture/commit/36dccea6e2c204b3da2a662d707906eab9c6ecac))
* **player:** 全屏播放结束后展示互动和推荐视频并避免重复弹出 ([45858ba](https://github.com/wenxig/pilinarafuture/commit/45858ba1aff459189810011ee0d47b46ba104186))
* **player:** 将弹幕发送、开关和设置移至播放器底栏 ([f55fab0](https://github.com/wenxig/pilinarafuture/commit/f55fab0a61ed931d610a7c1b5f97ccbde3af328a))
* **player:** 支持从全屏播放器右侧拉出相关视频并快速切换 ([1d1869d](https://github.com/wenxig/pilinarafuture/commit/1d1869da96e0671aee57bc1a3e344b53a5372331))
* **player:** 统一控制栏与侧边按钮的可中断阻尼动效和按压反馈 ([22e96de](https://github.com/wenxig/pilinarafuture/commit/22e96de5eea66ea0554c4b2e8b30f5c6c50c0294))
* **player:** 补齐弹幕合并快捷设置并调整全弹幕与小号转大号入口 ([cabe83b](https://github.com/wenxig/pilinarafuture/commit/cabe83b3fd977eda033dc4452e803f99d342714f))
* **player:** 音量滑动采用指数曲线并保留连续微调位移 ([625e07d](https://github.com/wenxig/pilinarafuture/commit/625e07da5cecc2e1cd053041e2e0ee77d49cdd83))
* **player:** 首帧就绪后淡出视频封面 ([e5fc270](https://github.com/wenxig/pilinarafuture/commit/e5fc270160c5f8868fb66a6d8507dc88bff5fd53))
* **player:** 首次打开视频详情时保留封面直至首帧就绪 ([7a3f8e6](https://github.com/wenxig/pilinarafuture/commit/7a3f8e64969d88c11693c8ae72cd2edc7e9ad674))
* **reply:** 为 AI 检测结果增加可反向的锚点浮层动画 ([cb78786](https://github.com/wenxig/pilinarafuture/commit/cb787869de8eaa84181ae926f9e33b4c41730b6c))
* **reply:** 点击动态和搜索视频的评论预览后定位并高亮评论 ([47a1d7d](https://github.com/wenxig/pilinarafuture/commit/47a1d7d6efb3d0ff173ed660f9d906f240b8acd7))
* **reply:** 统一评论排序入口并优化楼中楼阅读和操作反馈 ([d7b2d9c](https://github.com/wenxig/pilinarafuture/commit/d7b2d9c939263058d24741e57acf03ed7321453d))
* **shorts:** 接入视频弹幕并修复模糊封面背景白屏 ([a24ce9f](https://github.com/wenxig/pilinarafuture/commit/a24ce9f3ea58f6d72a8e113959bcd1806702bb63))
* **sync:** 同步小窗与播放修复、多分P问答和缓存、空降助手及筛选交互 ([0623189](https://github.com/wenxig/pilinarafuture/commit/06231894d5ebb5fa7d3b60a30ef94d844303e882))
* **ui:** 为加载指示器和倍速引导提供静态状态 ([31902a8](https://github.com/wenxig/pilinarafuture/commit/31902a8b0604d89b6859cade8445071e27736660))
* **ui:** 为搜索、个人空间和直播间增加跟随路由的局部动效 ([d1f8ac1](https://github.com/wenxig/pilinarafuture/commit/d1f8ac1f5e19d944c0d3eae727eb641acd9029f3))
* **ui:** 为评论动态等全站圆形用户头像接入头像框并按需补查 ([8d69d52](https://github.com/wenxig/pilinarafuture/commit/8d69d52e109f66722c70da719fd70fca8b8837d7))
* **ui:** 从图库回弹当前位置接管拖动并识别同向快甩 ([0f96f25](https://github.com/wenxig/pilinarafuture/commit/0f96f2519d4891b3967be6025fad5832e0922952))
* **ui:** 优化全局按钮按压反馈与主导航交互并适配减少动态效果 ([24d849c](https://github.com/wenxig/pilinarafuture/commit/24d849c4f82d8e0554b6a0f80958d22cb312e8dc))
* **ui:** 允许悬浮导航选中淡变中途反向 ([f1ca7f7](https://github.com/wenxig/pilinarafuture/commit/f1ca7f77361f0a86f47302088a6b68aa390b47b8))
* **ui:** 共享推荐页骨架屏动画并支持静态占位 ([14d1b0e](https://github.com/wenxig/pilinarafuture/commit/14d1b0e725bf10d40ab815b3a76f0e1398d46c02))
* **ui:** 加快折叠标题与账号面板反馈 ([cbe095a](https://github.com/wenxig/pilinarafuture/commit/cbe095a83317969ce97e7d60bd5d9976ec7bd87e))
* **ui:** 加快播放器快进和快退提示 ([6d56d11](https://github.com/wenxig/pilinarafuture/commit/6d56d1113cde254f8fd8ada48979c6c296ed4ec7))
* **ui:** 同步首页顶栏与底栏收放 ([bb6b662](https://github.com/wenxig/pilinarafuture/commit/bb6b662735681dbc80e4d008b965ccce17d0c912))
* **ui:** 固定扫码登录展示区域并单层淡入新状态 ([03e07b7](https://github.com/wenxig/pilinarafuture/commit/03e07b7fb58edeb53a77617ee41c97acd80e6a19))
* **ui:** 定义通用交互动效时长与曲线 ([25c34dc](https://github.com/wenxig/pilinarafuture/commit/25c34dcf54109e424cf84424b6db7f5c01c26661))
* **ui:** 按视口距离调整季度章节剧集和分集定位时长 ([8fa721e](https://github.com/wenxig/pilinarafuture/commit/8fa721ebe0f5c7e7d4b96d1937f3af92c701adea))
* **ui:** 支持双击中途反转图片缩放 ([8a39980](https://github.com/wenxig/pilinarafuture/commit/8a39980e06b5f6e5fb2cab0f1063d2e96a4a6503))
* **ui:** 改善路由进退场、视频封面转场与图片预览回弹 ([567724b](https://github.com/wenxig/pilinarafuture/commit/567724b9dc06a7b30c5acf773cd9cf0ff67515e1))
* **ui:** 淡入淡出小窗控制层并同步禁用隐藏按钮 ([670a122](https://github.com/wenxig/pilinarafuture/commit/670a122ff67345a114226e10e29db4222a792acf))
* **ui:** 统一视频动态和直播计数切换 ([33ee401](https://github.com/wenxig/pilinarafuture/commit/33ee4012d8f34a85b2986390b9c7413c886bbb5e))
* **ui:** 缩短批量勾选反馈并减小缩放幅度 ([64102c2](https://github.com/wenxig/pilinarafuture/commit/64102c28f95899aedb16b898af4fe8921082256c))
* **ui:** 补全用户头像框展示并支持动态挂件 ([63197db](https://github.com/wenxig/pilinarafuture/commit/63197dbcc268a65a3dacbba8bfccac0c1a8d1c49))
* **ui:** 让菜单和列表从触发元素变形展开并支持中途反向 ([0eb1a06](https://github.com/wenxig/pilinarafuture/commit/0eb1a06e3af0c35dd455fc66ec0b058f65c60365))
* **update:** 扩大更新说明阅读区并优化排版和滚动操作 ([f5bf131](https://github.com/wenxig/pilinarafuture/commit/f5bf13114b7be1c61cdab4c3cee6021f1b3ec64b))
* **update:** 新增预发布检查开关并隐藏安装包文件名 ([58f80ba](https://github.com/wenxig/pilinarafuture/commit/58f80bae9cc23dcb67ebba51002403e32bc6e772))
* **video:** 从各类视频卡片和异步播放入口衔接封面转场 ([fd1be23](https://github.com/wenxig/pilinarafuture/commit/fd1be230baa05d5174a689bec81fbb46d5b99e5a))
* **webview:** 为站内 H5 提供安卓客户端标识和容器信息桥接 ([8569252](https://github.com/wenxig/pilinarafuture/commit/85692526759ff643407f0df589410d2d70c25875))
* **webview:** 全屏自动扩大并在桌面端启用气泡控制栏 ([edb3dba](https://github.com/wenxig/pilinarafuture/commit/edb3dbac6494c22761a30e1abac0d3b14245f530))
* **webview:** 合并扩大与全屏操作并统一使用悬浮球 ([a61bc7e](https://github.com/wenxig/pilinarafuture/commit/a61bc7e81ec13905007ea490b6684e46a834d67e))
* **webview:** 在手机和桌面控制栏提供独立的全屏按钮 ([07af2d5](https://github.com/wenxig/pilinarafuture/commit/07af2d53544fe43b439b7ff5d3fa4029f5246434))
* **webview:** 支持移动端横竖屏切换和可贴边收起的悬浮顶栏 ([4ff5fe7](https://github.com/wenxig/pilinarafuture/commit/4ff5fe7001e07c96dec84bf9297f872768d7b86f))
* **webview:** 横屏气泡模式下再次按系统返回键才退出 ([f5482d2](https://github.com/wenxig/pilinarafuture/commit/f5482d26d1a0c0cef9834f8ab2fc1af1d71c7b5f))
* **webview:** 自动补齐站内登录 Cookie 并支持压缩顶栏 ([2597433](https://github.com/wenxig/pilinarafuture/commit/25974336d958b5dbdfa8a04a8b647f103af7ab67))
* **web:** 增加 Brotli 和 Base91 单文件油猴脚本试验构建 ([2b19739](https://github.com/wenxig/pilinarafuture/commit/2b19739cdfb939e94ec9208ddf283d25556da332))
* **web:** 将 Flutter 应用内嵌到单文件油猴脚本并保留 B 站网址 ([ad986db](https://github.com/wenxig/pilinarafuture/commit/ad986dbb1e392169d82a2db91873d05fcda4ec3b))
* **web:** 支持自定义网址转发哔哩哔哩请求和媒体资源 ([9a4f1fa](https://github.com/wenxig/pilinarafuture/commit/9a4f1fa05b60a31d93edb8eedab89d24d781d62c))

### Performance Improvements

* **danmaku:** 引入倒排索引、共享工作线程和分段提前发射并保留网页端合并 ([4e1a49c](https://github.com/wenxig/pilinarafuture/commit/4e1a49c26414b2afc76ca70d43ea8a1536941505))
* **danmaku:** 离线弹幕分段合并并优先处理当前播放位置 ([4e099c4](https://github.com/wenxig/pilinarafuture/commit/4e099c491947927dbba95898d557b25ff97dcb39))
* **test:** 过滤 Codex 临时路径以复用原生构建缓存 ([f288f7c](https://github.com/wenxig/pilinarafuture/commit/f288f7cbaf4fcc0e1516e81e0d2304d0037117b2))

**请谨慎更新，当前版本为预发布版本，可能包含未完成的功能或兼容性问题**

# [2.5.0-next.6](https://github.com/wenxig/pilinarafuture/compare/2.5.0-next.5...2.5.0-next.6) (2026-12-31)

### Bug Fixes

* **player:** 为控制栏轻触显隐留出双击间隔并放缓动效收尾 ([06f5e73](https://github.com/wenxig/pilinarafuture/commit/06f5e73554868b28fe02cbf37d672b05d7a471ca))
* **releaser:** 晋级正式版前仅校验预览版的 Android 包 ([1204943](https://github.com/wenxig/pilinarafuture/commit/1204943ec1c814561b84b81839d2ed1c21aba532))
* **search:** 让输入框和搜索正文跟随路由进度展开与收起 ([c2b8d1c](https://github.com/wenxig/pilinarafuture/commit/c2b8d1cdd1a962054c7931a21f570252218336a1))
* **webview:** 区分新旧版 B 站桥接返回格式，修复收藏集页面报错 ([75d9c53](https://github.com/wenxig/pilinarafuture/commit/75d9c53c71d1a0dd780aa162de2c5121c1b13cef))
* **webview:** 补齐旧版用户状态、分享渠道和容器信息的回调格式 ([91a41d1](https://github.com/wenxig/pilinarafuture/commit/91a41d18e11f1b0b3f88ee67786914665ccf7677))

### Features

* **player:** 首帧就绪后淡出视频封面 ([e5fc270](https://github.com/wenxig/pilinarafuture/commit/e5fc270160c5f8868fb66a6d8507dc88bff5fd53))
* **player:** 首次打开视频详情时保留封面直至首帧就绪 ([7a3f8e6](https://github.com/wenxig/pilinarafuture/commit/7a3f8e64969d88c11693c8ae72cd2edc7e9ad674))
* **video:** 从各类视频卡片和异步播放入口衔接封面转场 ([fd1be23](https://github.com/wenxig/pilinarafuture/commit/fd1be230baa05d5174a689bec81fbb46d5b99e5a))
* **webview:** 合并扩大与全屏操作并统一使用悬浮球 ([a61bc7e](https://github.com/wenxig/pilinarafuture/commit/a61bc7e81ec13905007ea490b6684e46a834d67e))

# [2.4.0](https://github.com/wenxig/pilinarafuture/compare/2.3.1...2.4.0) (2026-12-21)

### Bug Fixes

* **android:** 在页面恢复记录中保留视频方向 ([285e808](https://github.com/wenxig/pilinarafuture/commit/285e80807780f392ae9dfed6045fb81433716327))
* **build:** 修复发布构建的平台判断和 NewLibmpv 补丁 ([676e58a](https://github.com/wenxig/pilinarafuture/commit/676e58acff13912275dcbb96c224de2f97f68e81))
* **build:** 兼容 Windows 检出的 CRLF 并明确 Fork 校验失败原因 ([3162dcf](https://github.com/wenxig/pilinarafuture/commit/3162dcf0d6d8a9ba448c6b5cc737f72ee68ff02e))
* **cdn:** 普通地址选择按需读取漫游设置 ([57519cb](https://github.com/wenxig/pilinarafuture/commit/57519cb21a2fc145cc06884ff410017e627b17e0))
* **ci:** 为 Web 构建应用 Flutter 和依赖补丁 ([6cc0ca9](https://github.com/wenxig/pilinarafuture/commit/6cc0ca99fb4c50fbaa247ea23f45805f23130eec))
* **ci:** 为 Windows 发布任务安装 Flutter 解压工具 ([6398dce](https://github.com/wenxig/pilinarafuture/commit/6398dce3b9dc219a26d3b93f7dd2de3935a65fcb))
* **ci:** 修复 iOS 发布构建的 Xcode 选择和极验补丁 ([20c1b27](https://github.com/wenxig/pilinarafuture/commit/20c1b275218768242b5271109f7455cc509ac728))
* **ci:** 修复 macOS 发布构建复用已打补丁的 Flutter SDK ([cb92346](https://github.com/wenxig/pilinarafuture/commit/cb92346bac35ef4010990e95c5bcddde876e2b73))
* **ci:** 将发布看门狗默认重试次数调整为十次 ([4fcfd4d](https://github.com/wenxig/pilinarafuture/commit/4fcfd4d8817857557257f9129284e50267fc35a6))
* **ci:** 添加发布 Runner 容量不足自动重试看门狗 ([365d1d2](https://github.com/wenxig/pilinarafuture/commit/365d1d211ebc3ff25af98e926665b44ee0274d81))
* **danmaku:** 修复跨月逐日对照范围 ([771c4c8](https://github.com/wenxig/pilinarafuture/commit/771c4c8020b76b4b52564be3285a189f5122965b))
* **danmaku:** 全屏切换时重排在途弹幕 ([f064efc](https://github.com/wenxig/pilinarafuture/commit/f064efc3e7eeb42688febaa8a2b5de5a4592db81))
* **danmaku:** 回收归档空间并清理失败的导出 ([6a589f3](https://github.com/wenxig/pilinarafuture/commit/6a589f36034824400b26f14e23003e8f02ab25db))
* **danmaku:** 完善登录恢复和跨窗口归档读取 ([a4b4784](https://github.com/wenxig/pilinarafuture/commit/a4b4784d41e6167ac86b080a652b040211fab017))
* **danmaku:** 将非全屏互动弹幕宽高放大至原来的 4/3 ([e68724f](https://github.com/wenxig/pilinarafuture/commit/e68724fc0859a61f0d708b74fc755a23b6e73f4f))
* **danmaku:** 统一归档请求重试并验证跨年续传 ([ecbd421](https://github.com/wenxig/pilinarafuture/commit/ecbd421b7c59b23732112a62982e44401af03ab1))
* **danmaku:** 调整文字排版使更整齐 ([63b01fb](https://github.com/wenxig/pilinarafuture/commit/63b01fb1a5a8d4864e1fee9626693ff5b3954503))
* **font:** 修复启动时字体装载超时回调类型异常 ([de24081](https://github.com/wenxig/pilinarafuture/commit/de24081a1e97b378635f0a2b1f0f45e8add3c466))
* **history:** 兼容 PiliPlay 搜索记录与本地数据包 ([ca1d3c9](https://github.com/wenxig/pilinarafuture/commit/ca1d3c9c294cb46624a27ab0c4b3c48602920d8c))
* **player:** 仅在原生播放器就绪时采样网速 ([6026993](https://github.com/wenxig/pilinarafuture/commit/6026993f31f858e03e024b6ff374b4e2b4ff8a5c))
* **player:** 修复网速组件在 Windows NewLibmpv 构建中的编译错误 ([9dc8ccb](https://github.com/wenxig/pilinarafuture/commit/9dc8ccb06de5262f196a970bbe1195cc3813f79d))
* **player:** 将全屏网速移至进度条右端上方，避开换行按钮 ([bfa48b2](https://github.com/wenxig/pilinarafuture/commit/bfa48b25b2ae69276beae0af5aca6e9872dac147))
* **player:** 移除右上角网速并随全屏状态更新进度条上方的指示 ([26f6745](https://github.com/wenxig/pilinarafuture/commit/26f6745d4f19708da5211ff820c743d9ea7c3401))
* **recommend:** 统一使用 App 原因选择接口提交不感兴趣 ([2aa22fa](https://github.com/wenxig/pilinarafuture/commit/2aa22fa07bfc8a0fd8b096c787300bda1e338ee9))
* **releaser:** 按发布条目正文去重并忽略提交哈希 ([7c8c9d4](https://github.com/wenxig/pilinarafuture/commit/7c8c9d4104847b3da733dd290622dc1b59c7945b))
* **release:** 禁止使用调试签名发布安卓安装包 ([76b1382](https://github.com/wenxig/pilinarafuture/commit/76b13821d9f71882946478a6f08bd4f64880c5eb))
* **reply:** 优化 UP 主点赞标签样式与换行对齐 ([b4a9261](https://github.com/wenxig/pilinarafuture/commit/b4a9261e12541904c435238bcb6a2a24b008b293))
* **reply:** 提前显示正文 AI 率并隔离头像推理 ([9f2980b](https://github.com/wenxig/pilinarafuture/commit/9f2980b5678ccff77f2217323f373bf515982337))
* **reply:** 改用分层 AI 评论过滤并修复标记反馈 ([6a264c7](https://github.com/wenxig/pilinarafuture/commit/6a264c760f9d451e4c2a1ada6f2ea9f9862326e3))
* **reply:** 精简AI率并显示被保留评论的真实置信度 ([2a0d491](https://github.com/wenxig/pilinarafuture/commit/2a0d4917dad41fdc16e4cb5a0d62a2898c719f25))
* **reply:** 评论定位和楼中楼请求全程保留长编号精度 ([c984e97](https://github.com/wenxig/pilinarafuture/commit/c984e9757ca6551bc122b78e1ffab9a4648a28c1))
* **router:** 保留音乐详情的 MA 编号并生成字符串目标 ([44d5c19](https://github.com/wenxig/pilinarafuture/commit/44d5c19a2ee0f7682efdf69040b81d67dc04b447))
* **router:** 切换搜索与收藏分区时同步 Android 恢复记录 ([8740a9a](https://github.com/wenxig/pilinarafuture/commit/8740a9a49deaa2340aeada99f30c33b56391d405))
* **router:** 在日志分支前统一初始化导航观察器和恢复回调 ([603742a](https://github.com/wenxig/pilinarafuture/commit/603742a973156911cfcc5b55a2101fca1e77bccf))
* **router:** 拒绝超出 51 位范围的视频别名 ([7ccda70](https://github.com/wenxig/pilinarafuture/commit/7ccda70374e9d7c5721b5cf8f9280496e91b840f))
* **router:** 用访问编号隔离播放器换集与小窗恢复状态 ([64c92ac](https://github.com/wenxig/pilinarafuture/commit/64c92acb160f34bb3f123c5394a776b84d7277a1))
* **router:** 重建历史页面时隔离旧实例并验证过期回调 ([686319c](https://github.com/wenxig/pilinarafuture/commit/686319cfe3f5a4e4a753ac529df2e6dfbd50584a))
* **rules:** 按官方规则处理相对 XPath 与属性条件 ([10f6b16](https://github.com/wenxig/pilinarafuture/commit/10f6b16bc12609c9546278a3afb56ddb16ff7860))
* **rules:** 正确读取 XPath 属性节点值 ([4f1ccb5](https://github.com/wenxig/pilinarafuture/commit/4f1ccb5fc7c472f00dc583977091c98a197f36ee))
* **search:** 隔离连续提交和分页请求并恢复异常重试与建议开关 ([32c4145](https://github.com/wenxig/pilinarafuture/commit/32c414568d23ff0eb5c81d2bffaf8eee27be6eb1))
* **settings:** 拖动滑块时实时预览当前数值和选项 ([0be12b3](https://github.com/wenxig/pilinarafuture/commit/0be12b3bf1c6208172942e230fae23db2080b1b2))
* **settings:** 校验枚举索引、名称和列表并拒绝无效备份 ([636ec5d](https://github.com/wenxig/pilinarafuture/commit/636ec5d69d746dfb2b195bebcdf420bcfb461c81))
* **settings:** 跨存储区恢复完成后再向订阅者发布变更 ([ab4aa75](https://github.com/wenxig/pilinarafuture/commit/ab4aa758a3c52b3c70c106717d8330a0cff5c620))
* **shorts:** 使用播放请求头并按当前账号获取收藏夹 ([82f4981](https://github.com/wenxig/pilinarafuture/commit/82f498108ba605403b81ca182ca60c5704a597fc))
* **shorts:** 页面关闭后停止筛选并在后台释放播放 ([3bc6333](https://github.com/wenxig/pilinarafuture/commit/3bc6333660fab5c45ac3f623b75a45f3cf69d6eb))
* **storage:** 合并写入后自动落盘并限制持续修改的刷新等待时间 ([ba8b799](https://github.com/wenxig/pilinarafuture/commit/ba8b79964b1ba6e668488b770e7b5fd6d7cf6e59))
* **theme:** 为苹果平台保留支持侧滑的默认转场 ([701fb17](https://github.com/wenxig/pilinarafuture/commit/701fb17dffe633b512ac679b83cc347189c71d20))
* **ui:** 修复底栏隐藏仍然占据高度的问题 ([7fb4ae6](https://github.com/wenxig/pilinarafuture/commit/7fb4ae681909ab334726cd7691f9bf63ffd6ef17))
* **video:** 为简介和相关视频的延迟构造传入所属播放器 ([75ec290](https://github.com/wenxig/pilinarafuture/commit/75ec2905c91f662dd630bcde79452474d34cc708))
* **video:** 修复AI总结图标与网速布局冲突 ([a99711b](https://github.com/wenxig/pilinarafuture/commit/a99711b3d04b8903da891e3c810dfee48699c03f))
* **web:** 使用浏览器可读的字幕地址并同步音视频音量 ([c777291](https://github.com/wenxig/pilinarafuture/commit/c7772911b8fbb28a4c7838ddf0d122f4d1525572))
* **web:** 在浏览器复用弹幕聚类算法并验证播放适配 ([03a314a](https://github.com/wenxig/pilinarafuture/commit/03a314adb7bf2dc668d7593b5132bd0ceb915249))
* **web:** 弹幕库后台等待独占锁并在前页关闭后接管 ([0c9d0f2](https://github.com/wenxig/pilinarafuture/commit/0c9d0f27da00127678a5c0ffc3a1fc5c6968a35c))
* **web:** 恢复来源页面路由并兼容浏览器整数范围 ([6361b0f](https://github.com/wenxig/pilinarafuture/commit/6361b0f49e1a0eec80c8803c0e2313f896b9c0fe))
* **web:** 补齐字幕流订阅类型的导入 ([6e746ca](https://github.com/wenxig/pilinarafuture/commit/6e746ca728618bada91521c4c19a28fb5f4f5da8))
* **web:** 避免 AV 与 BV 互转截断高位导致换 P 地址失效 ([77f8cfb](https://github.com/wenxig/pilinarafuture/commit/77f8cfb0d1a8c64cbc8e890914464bc762f013cc))
* 修复空降助手问题 ([d6a855b](https://github.com/wenxig/pilinarafuture/commit/d6a855ba07245cf149df752061591dee0507cc78))

### Features

* **ai:** 同步 Anti-DeepSeek v1.3.0 并按评论长度应用模型阈值 ([afe8f18](https://github.com/wenxig/pilinarafuture/commit/afe8f181afd0fe2df733435a876563696f566cf8))
* **ai:** 支持多套接口配置和视频内切换模型 ([15c08cd](https://github.com/wenxig/pilinarafuture/commit/15c08cdcc6c0e1455e6e0ac65fe5682115510abe))
* **ai:** 支持通过 ChatGPT 设备码登录 Codex 进行视频总结 ([8d03fa7](https://github.com/wenxig/pilinarafuture/commit/8d03fa73c2aad3de79bd4a7d74c94be9df789d1c))
* **ai:** 添加评论过滤预设和自定义规则 ([779b297](https://github.com/wenxig/pilinarafuture/commit/779b29723bab1288abbf57494b41256fba35aa3a))
* **article:** 移植专栏阅读设置与听书播放 ([8ab5f06](https://github.com/wenxig/pilinarafuture/commit/8ab5f069cecb25121b00987b3dc279cd4eb7c92e))
* **audio:** 接入智能音量平衡与播放器实时调节 ([92a99d4](https://github.com/wenxig/pilinarafuture/commit/92a99d40366dd57d535bd3e0cb545ec98777c31b))
* **danmaku:** 将已请求的原始分段复用于下载归档 ([994b135](https://github.com/wenxig/pilinarafuture/commit/994b135c02850f4de6d6f299970dd7ec57bc62b9))
* **danmaku:** 按设定字号的三分之二显示小号弹幕并支持统一为大号 ([bae41c5](https://github.com/wenxig/pilinarafuture/commit/bae41c549af5a73bdbd88bebf90e7b4249facb98))
* **danmaku:** 添加历史弹幕归档队列与下载管理 ([e968ee5](https://github.com/wenxig/pilinarafuture/commit/e968ee5ff9d3295e1d2446a0f0f4e481c94f593e))
* **extension:** 集成浏览器扩展的完整 Web 资源打包 ([8157840](https://github.com/wenxig/pilinarafuture/commit/8157840f95c3775bd3d8de997c9850d3e4394cb6))
* **feed:** 推荐流去重并限制同一作者连续出现 ([2f03e8c](https://github.com/wenxig/pilinarafuture/commit/2f03e8c962eccbd2fb7b6505970fc537772b3029))
* **grpc:** 同步评论父用户、热评信息与热点卡片协议 ([f2ffd37](https://github.com/wenxig/pilinarafuture/commit/f2ffd371e91a4b634847602925e45219badf30d8))
* **i18n:** 迁移应用界面文案至独立中文 JSON ([5bcd438](https://github.com/wenxig/pilinarafuture/commit/5bcd438e67383ec17fc96cd58a2f17717fc68f3c))
* **icon:** 图标更新 ([c68ae46](https://github.com/wenxig/pilinarafuture/commit/c68ae465f00f60fcded1fe4fa049b47e43a279db))
* idn ([dcf951e](https://github.com/wenxig/pilinarafuture/commit/dcf951e1b4228f49f0d19d6887dcea54aa84fa11))
* **ios:** 随稳定版发布 AltStore 和 SideStore 订阅源 ([1f78155](https://github.com/wenxig/pilinarafuture/commit/1f7815519ce62d1499b0147b47e7f4f7a4a3e274))
* **nav:** 接入首页快捷导航、横屏底栏和可选推荐预设 ([d1a5929](https://github.com/wenxig/pilinarafuture/commit/d1a5929718581ef622ebf42a43e7c43c969e2a8f))
* **player:** 复用原始分段并按媒体时间绘制全弹幕 ([00340d2](https://github.com/wenxig/pilinarafuture/commit/00340d294692f9efefe0d9254f52e04d19593ec4))
* **player:** 改用指数曲线调节亮度并缩短滑动距离 ([5fa2ce7](https://github.com/wenxig/pilinarafuture/commit/5fa2ce761cc5f2b16fd05a74c77b04c5b1a5c66f))
* **player:** 显示实时网速并记录缓冲与线路切换耗时 ([47863af](https://github.com/wenxig/pilinarafuture/commit/47863af872a95712daa72e5ad6db1c041019596e))
* **releaser:** 预发布和正式版默认以来源分支覆盖目标文件树 ([6ab2798](https://github.com/wenxig/pilinarafuture/commit/6ab2798b35ad65b2edb0c55974097720585663aa))
* **releaser:** 预检正式版合并并在发布验证通过后同步分支 ([c611d7d](https://github.com/wenxig/pilinarafuture/commit/c611d7dd338f3089e220b6ae88f10a0c96ed1319))
* **release:** 发布油猴脚本、Chrome 和 Firefox 扩展及配套 Web 资源 ([6dd72c4](https://github.com/wenxig/pilinarafuture/commit/6dd72c42cafb9384245fcdefb9d42cf49a7fc5f1))
* **reply:** 增加过滤列表、平反和日志筛选 ([ea6fafd](https://github.com/wenxig/pilinarafuture/commit/ea6fafdb42705bcb33e6e546f893807c279081dc))
* **reply:** 异步检测评论并侧滑收起命中项 ([1fea2cf](https://github.com/wenxig/pilinarafuture/commit/1fea2cf3ae654693658ebd89f314f373855d4d70))
* **reply:** 显示评论AI率并添加子评论预览点赞 ([257e068](https://github.com/wenxig/pilinarafuture/commit/257e068cf247aad2f1de45cafbd5637dddc05d8a))
* **reply:** 添加本地 AI 评论过滤与漏判反馈导出 ([a8f6914](https://github.com/wenxig/pilinarafuture/commit/a8f6914d2d8ef13c29ba671ba912b464202a6960))
* **reply:** 统一异步评论过滤并支持时间基线和保留规则 ([15d748a](https://github.com/wenxig/pilinarafuture/commit/15d748a80d08d184cf23bcc9fa158c10c437fade))
* **roaming:** 接入地区解析、台港搜索和番剧备用线路 ([0e29d9d](https://github.com/wenxig/pilinarafuture/commit/0e29d9d66b5046e8ab22e5656a02d4b7f6e05663))
* **router:** 保留空间搜索关键词和动态分区 ([22662a5](https://github.com/wenxig/pilinarafuture/commit/22662a5134549e07fb4d1f3c17d768c6ba389292))
* **router:** 按浏览器历史条目恢复搜索分区滚动位置 ([c51b941](https://github.com/wenxig/pilinarafuture/commit/c51b9410cca9323b9e757112a44ed4a4128d4f11))
* **router:** 接入排行榜、直播分区、影视索引和全屏设置并保留关注用户身份 ([9261ba4](https://github.com/wenxig/pilinarafuture/commit/9261ba41c56d6d193886c1a3dad822e9cbf6e68c))
* **router:** 接入文件路由、浏览器导航与页面恢复 ([6f754b7](https://github.com/wenxig/pilinarafuture/commit/6f754b77df3b0e08fe5b229faac7cf1ad799d9a1))
* **rules:** 同步 Kazumi 规则并支持多源搜索与选集 ([9d2b410](https://github.com/wenxig/pilinarafuture/commit/9d2b410d33d6fd3860a467e201f089edef4d5878))
* **settings:** 为完整数据包导入接入设置预览和取消操作 ([843f733](https://github.com/wenxig/pilinarafuture/commit/843f7339e039985c219929316c348acb3ca990dd))
* **settings:** 声明平台和开关依赖并检查配置生成结果 ([2c33847](https://github.com/wenxig/pilinarafuture/commit/2c338473d2bcca4b3784089ccf6f95834143a0dd))
* **settings:** 导出 PiliPlus 兼容配置并识别旧扁平设置 ([35654c3](https://github.com/wenxig/pilinarafuture/commit/35654c3ea1d3a6b06b1822bce47606133d28a574))
* **settings:** 按配置目录过滤备份并在启动时恢复中断的导入 ([6dfb17d](https://github.com/wenxig/pilinarafuture/commit/6dfb17d018f1e2cd39e3aa03ea9dd28de54997b7))
* **settings:** 支持嵌套分类表单和搜索重置及操作按钮 ([99250da](https://github.com/wenxig/pilinarafuture/commit/99250dad30ae957bf089ab6575d0703c838d565b))
* **settings:** 支持嵌套属性批量编辑和单独重置 ([c3a55ad](https://github.com/wenxig/pilinarafuture/commit/c3a55ad1cda892fee0de2b8b16ab959e75a416ac))
* **settings:** 滑块预览限流并合并连续调节的持久化写入 ([de0644a](https://github.com/wenxig/pilinarafuture/commit/de0644acc4a4531b0f47001fc41030fdb5b14cfd))
* **settings:** 生成数值文本编辑器并绑定专用设置操作 ([81b3fb2](https://github.com/wenxig/pilinarafuture/commit/81b3fb243442808929f7c0c7572ebe6ecbe4f7e7))
* **settings:** 生成配置目录和类型化偏好键并迁移基础开关 ([e8e4041](https://github.com/wenxig/pilinarafuture/commit/e8e4041cfbce84c14287124462568381a7fdaa7d))
* **settings:** 统一常用配置的滑块步长和小数精度 ([048c38b](https://github.com/wenxig/pilinarafuture/commit/048c38b2d33a48197a5a5e64fb02fbe30d4f38ab))
* **settings:** 补齐默认设置页的设置入口 ([e420d1b](https://github.com/wenxig/pilinarafuture/commit/e420d1bda975c41c48a79fc6ef80f6d7f5c0a936))
* **settings:** 让设置首页和宽屏侧栏使用声明式分类 ([fa90256](https://github.com/wenxig/pilinarafuture/commit/fa90256e467fac13badf76b6a54befe211a09843))
* **settings:** 调整播放、弹幕、我的页及 AI 评论过滤默认设置 ([a6b6e50](https://github.com/wenxig/pilinarafuture/commit/a6b6e50957fa9accd899e0ba7140fd23ea58237e))
* **settings:** 调整首页、播放和评论的默认配置 ([8840a9c](https://github.com/wenxig/pilinarafuture/commit/8840a9c85674cfdf91efb85a8a3bc1fa3e5976b6))
* **settings:** 通过稳定节点链接打开嵌套设置和操作入口 ([7d2d779](https://github.com/wenxig/pilinarafuture/commit/7d2d779bf93b81070441309d151d37c6d2683432))
* **settings:** 预览本地与远程恢复并支持仅合并设置 ([c3cb5fc](https://github.com/wenxig/pilinarafuture/commit/c3cb5fc58176ada08723721f9c0b014d72b3f10b))
* **shorts:** 接入竖屏短视频流、互动和分页评论 ([8caa77a](https://github.com/wenxig/pilinarafuture/commit/8caa77a0cac62c9f9d77707f804c33a40a3654f1))
* **shorts:** 支持全宽高视频与背景填充设置 ([63d6516](https://github.com/wenxig/pilinarafuture/commit/63d6516a70f3b922e2f2ebf8d99b1d5884429019))
* **storage:** 使用本地 SQLite WebAssembly 与浏览器存储保存弹幕 ([a88aaff](https://github.com/wenxig/pilinarafuture/commit/a88aaffb105c1b3b582a9ffa82c24dbd079b28bd))
* **storage:** 按键合并连续写入并在切后台和退出时落盘 ([0718183](https://github.com/wenxig/pilinarafuture/commit/0718183fd1eb8705028546b4715ea78b87602957))
* **sync:** 移植上游播放器布局、续播、弹幕、评论、勋章和离线缓存更新 ([36c7ade](https://github.com/wenxig/pilinarafuture/commit/36c7ade96c9533a6b31ee3978f4eb29b02e86adc))
* **theme:** 支持中英文字体分配和自定义字体启动加载 ([3738f97](https://github.com/wenxig/pilinarafuture/commit/3738f97d92090740a1b0b4aaf20102a50ea748f7))
* **ui:** 更换应用图标 ([7c3a0af](https://github.com/wenxig/pilinarafuture/commit/7c3a0afcf4e5af3b31a46e8c024211fa6282f44c))
* **update:** 使用 Markdown 渲染更新弹窗中的版本说明 ([5383c67](https://github.com/wenxig/pilinarafuture/commit/5383c67277524984280a5607683c0173e9f52b95))
* **upload:** 从文件选择器按分片读取投稿视频 ([cbd68db](https://github.com/wenxig/pilinarafuture/commit/cbd68db2559af353a26ed6ad01e804f41d8beff3))
* **upload:** 支持本地视频分片上传与原创转载投稿 ([e6696ad](https://github.com/wenxig/pilinarafuture/commit/e6696adae3df7608bfcc6e7e3a5f5ec9cd2c7859))
* **web:** 接入油猴页面跳转与跨域请求适配器 ([d310e97](https://github.com/wenxig/pilinarafuture/commit/d310e97ae5449f84f9a8a9356b50bf9754ffb138))
* **web:** 通过 Flutter 错误钩子记录浏览器异常 ([bdc6e95](https://github.com/wenxig/pilinarafuture/commit/bdc6e954e87fb6ed78af71ab484d84dce397c3c1))
* **windows:** 默认使用新版 libmpv 并移除旧版构建 ([737165f](https://github.com/wenxig/pilinarafuture/commit/737165f5e3f67d685f6ec7c317d8f6a3722787d1))
* 接入 RogerMod CDN 并完善 Android 音频混播 ([ae57d88](https://github.com/wenxig/pilinarafuture/commit/ae57d88df3d439d3e395fb02247ba70919be5100))

### Performance Improvements

* **danmaku:** 按覆盖顺序批绘文字图集并复用排版 ([176cb4c](https://github.com/wenxig/pilinarafuture/commit/176cb4ce07a00ada7ce8d796fd4aa2125d126e74))
* **player:** 优先恢复阻塞分片并优化多 CDN 接管 ([2091ac2](https://github.com/wenxig/pilinarafuture/commit/2091ac2242b9a892ccc016b2ffa4b0ab39adc3f3))

**请谨慎更新，当前版本为预发布版本，可能包含未完成的功能或兼容性问题**

# [2.4.0-next.8](https://github.com/wenxig/pilinarafuture/compare/2.4.0-next.7...2.4.0-next.8) (2026-12-21)

### Features

* **update:** 使用 Markdown 渲染更新弹窗中的版本说明 ([5383c67](https://github.com/wenxig/pilinarafuture/commit/5383c67277524984280a5607683c0173e9f52b95))

**请谨慎更新，当前版本为预发布版本，可能包含未完成的功能或兼容性问题**

# [2.4.0-next.4](https://github.com/wenxig/pilinarafuture/compare/2.4.0-next.3...2.4.0-next.4) (2026-12-18)

### Bug Fixes

* **danmaku:** 将非全屏互动弹幕宽高放大至原来的 4/3 ([e68724f](https://github.com/wenxig/pilinarafuture/commit/e68724fc0859a61f0d708b74fc755a23b6e73f4f))
* **reply:** 提前显示正文 AI 率并隔离头像推理 ([9f2980b](https://github.com/wenxig/pilinarafuture/commit/9f2980b5678ccff77f2217323f373bf515982337))
* **ui:** 修复底栏隐藏仍然占据高度的问题 ([7fb4ae6](https://github.com/wenxig/pilinarafuture/commit/7fb4ae681909ab334726cd7691f9bf63ffd6ef17))

**请谨慎更新，当前版本为预发布版本，可能包含未完成的功能或兼容性问题**

# [2.4.0-next.3](https://github.com/wenxig/pilinarafuture/compare/2.4.0-next.2...2.4.0-next.3) (2026-12-12)

### Bug Fixes

* **android:** 在页面恢复记录中保留视频方向 ([285e808](https://github.com/wenxig/pilinarafuture/commit/285e80807780f392ae9dfed6045fb81433716327))
* **danmaku:** 调整文字排版使更整齐 ([63b01fb](https://github.com/wenxig/pilinarafuture/commit/63b01fb1a5a8d4864e1fee9626693ff5b3954503))
* **reply:** 评论定位和楼中楼请求全程保留长编号精度 ([c984e97](https://github.com/wenxig/pilinarafuture/commit/c984e9757ca6551bc122b78e1ffab9a4648a28c1))
* **router:** 保留音乐详情的 MA 编号并生成字符串目标 ([44d5c19](https://github.com/wenxig/pilinarafuture/commit/44d5c19a2ee0f7682efdf69040b81d67dc04b447))
* **router:** 切换搜索与收藏分区时同步 Android 恢复记录 ([8740a9a](https://github.com/wenxig/pilinarafuture/commit/8740a9a49deaa2340aeada99f30c33b56391d405))
* **router:** 在日志分支前统一初始化导航观察器和恢复回调 ([603742a](https://github.com/wenxig/pilinarafuture/commit/603742a973156911cfcc5b55a2101fca1e77bccf))
* **router:** 拒绝超出 51 位范围的视频别名 ([7ccda70](https://github.com/wenxig/pilinarafuture/commit/7ccda70374e9d7c5721b5cf8f9280496e91b840f))
* **router:** 用访问编号隔离播放器换集与小窗恢复状态 ([64c92ac](https://github.com/wenxig/pilinarafuture/commit/64c92acb160f34bb3f123c5394a776b84d7277a1))
* **router:** 重建历史页面时隔离旧实例并验证过期回调 ([686319c](https://github.com/wenxig/pilinarafuture/commit/686319cfe3f5a4e4a753ac529df2e6dfbd50584a))
* **search:** 隔离连续提交和分页请求并恢复异常重试与建议开关 ([32c4145](https://github.com/wenxig/pilinarafuture/commit/32c414568d23ff0eb5c81d2bffaf8eee27be6eb1))
* **video:** 为简介和相关视频的延迟构造传入所属播放器 ([75ec290](https://github.com/wenxig/pilinarafuture/commit/75ec2905c91f662dd630bcde79452474d34cc708))
* **web:** 使用浏览器可读的字幕地址并同步音视频音量 ([c777291](https://github.com/wenxig/pilinarafuture/commit/c7772911b8fbb28a4c7838ddf0d122f4d1525572))
* **web:** 在浏览器复用弹幕聚类算法并验证播放适配 ([03a314a](https://github.com/wenxig/pilinarafuture/commit/03a314adb7bf2dc668d7593b5132bd0ceb915249))
* **web:** 弹幕库后台等待独占锁并在前页关闭后接管 ([0c9d0f2](https://github.com/wenxig/pilinarafuture/commit/0c9d0f27da00127678a5c0ffc3a1fc5c6968a35c))
* **web:** 避免 AV 与 BV 互转截断高位导致换 P 地址失效 ([77f8cfb](https://github.com/wenxig/pilinarafuture/commit/77f8cfb0d1a8c64cbc8e890914464bc762f013cc))

### Features

* **release:** 发布油猴脚本、Chrome 和 Firefox 扩展及配套 Web 资源 ([6dd72c4](https://github.com/wenxig/pilinarafuture/commit/6dd72c42cafb9384245fcdefb9d42cf49a7fc5f1))
* **router:** 保留空间搜索关键词和动态分区 ([22662a5](https://github.com/wenxig/pilinarafuture/commit/22662a5134549e07fb4d1f3c17d768c6ba389292))
* **router:** 按浏览器历史条目恢复搜索分区滚动位置 ([c51b941](https://github.com/wenxig/pilinarafuture/commit/c51b9410cca9323b9e757112a44ed4a4128d4f11))
* **router:** 接入排行榜、直播分区、影视索引和全屏设置并保留关注用户身份 ([9261ba4](https://github.com/wenxig/pilinarafuture/commit/9261ba41c56d6d193886c1a3dad822e9cbf6e68c))
* **router:** 接入文件路由、浏览器导航与页面恢复 ([6f754b7](https://github.com/wenxig/pilinarafuture/commit/6f754b77df3b0e08fe5b229faac7cf1ad799d9a1))

**请谨慎更新，当前版本为预发布版本，可能包含未完成的功能或兼容性问题**

# [2.4.0-next.2](https://github.com/wenxig/pilinarafuture/compare/2.4.0-next.1...2.4.0-next.2) (2026-12-12)

### Bug Fixes

* **build:** 修复发布构建的平台判断和 NewLibmpv 补丁 ([676e58a](https://github.com/wenxig/pilinarafuture/commit/676e58acff13912275dcbb96c224de2f97f68e81))
* **ci:** 为 Windows 发布任务安装 Flutter 解压工具 ([6398dce](https://github.com/wenxig/pilinarafuture/commit/6398dce3b9dc219a26d3b93f7dd2de3935a65fcb))
* **ci:** 将发布看门狗默认重试次数调整为十次 ([4fcfd4d](https://github.com/wenxig/pilinarafuture/commit/4fcfd4d8817857557257f9129284e50267fc35a6))
* **ci:** 添加发布 Runner 容量不足自动重试看门狗 ([365d1d2](https://github.com/wenxig/pilinarafuture/commit/365d1d211ebc3ff25af98e926665b44ee0274d81))
* **danmaku:** 修复跨月逐日对照范围 ([771c4c8](https://github.com/wenxig/pilinarafuture/commit/771c4c8020b76b4b52564be3285a189f5122965b))
* **danmaku:** 回收归档空间并清理失败的导出 ([6a589f3](https://github.com/wenxig/pilinarafuture/commit/6a589f36034824400b26f14e23003e8f02ab25db))
* **danmaku:** 完善登录恢复和跨窗口归档读取 ([a4b4784](https://github.com/wenxig/pilinarafuture/commit/a4b4784d41e6167ac86b080a652b040211fab017))
* **danmaku:** 统一归档请求重试并验证跨年续传 ([ecbd421](https://github.com/wenxig/pilinarafuture/commit/ecbd421b7c59b23732112a62982e44401af03ab1))
* **recommend:** 统一使用 App 原因选择接口提交不感兴趣 ([2aa22fa](https://github.com/wenxig/pilinarafuture/commit/2aa22fa07bfc8a0fd8b096c787300bda1e338ee9))
* **release:** 禁止使用调试签名发布安卓安装包 ([76b1382](https://github.com/wenxig/pilinarafuture/commit/76b13821d9f71882946478a6f08bd4f64880c5eb))
* **reply:** 改用分层 AI 评论过滤并修复标记反馈 ([6a264c7](https://github.com/wenxig/pilinarafuture/commit/6a264c760f9d451e4c2a1ada6f2ea9f9862326e3))
* **reply:** 精简AI率并显示被保留评论的真实置信度 ([2a0d491](https://github.com/wenxig/pilinarafuture/commit/2a0d4917dad41fdc16e4cb5a0d62a2898c719f25))
* **video:** 修复AI总结图标与网速布局冲突 ([a99711b](https://github.com/wenxig/pilinarafuture/commit/a99711b3d04b8903da891e3c810dfee48699c03f))
* **web:** 恢复来源页面路由并兼容浏览器整数范围 ([6361b0f](https://github.com/wenxig/pilinarafuture/commit/6361b0f49e1a0eec80c8803c0e2313f896b9c0fe))
* **web:** 补齐字幕流订阅类型的导入 ([6e746ca](https://github.com/wenxig/pilinarafuture/commit/6e746ca728618bada91521c4c19a28fb5f4f5da8))

### Features

* **ai:** 添加评论过滤预设和自定义规则 ([779b297](https://github.com/wenxig/pilinarafuture/commit/779b29723bab1288abbf57494b41256fba35aa3a))
* **danmaku:** 将已请求的原始分段复用于下载归档 ([994b135](https://github.com/wenxig/pilinarafuture/commit/994b135c02850f4de6d6f299970dd7ec57bc62b9))
* **danmaku:** 添加历史弹幕归档队列与下载管理 ([e968ee5](https://github.com/wenxig/pilinarafuture/commit/e968ee5ff9d3295e1d2446a0f0f4e481c94f593e))
* **extension:** 集成浏览器扩展的完整 Web 资源打包 ([8157840](https://github.com/wenxig/pilinarafuture/commit/8157840f95c3775bd3d8de997c9850d3e4394cb6))
* idn ([dcf951e](https://github.com/wenxig/pilinarafuture/commit/dcf951e1b4228f49f0d19d6887dcea54aa84fa11))
* **player:** 复用原始分段并按媒体时间绘制全弹幕 ([00340d2](https://github.com/wenxig/pilinarafuture/commit/00340d294692f9efefe0d9254f52e04d19593ec4))
* **reply:** 显示评论AI率并添加子评论预览点赞 ([257e068](https://github.com/wenxig/pilinarafuture/commit/257e068cf247aad2f1de45cafbd5637dddc05d8a))
* **reply:** 统一异步评论过滤并支持时间基线和保留规则 ([15d748a](https://github.com/wenxig/pilinarafuture/commit/15d748a80d08d184cf23bcc9fa158c10c437fade))
* **settings:** 补齐默认设置页的设置入口 ([e420d1b](https://github.com/wenxig/pilinarafuture/commit/e420d1bda975c41c48a79fc6ef80f6d7f5c0a936))
* **shorts:** 支持全宽高视频与背景填充设置 ([63d6516](https://github.com/wenxig/pilinarafuture/commit/63d6516a70f3b922e2f2ebf8d99b1d5884429019))
* **storage:** 使用本地 SQLite WebAssembly 与浏览器存储保存弹幕 ([a88aaff](https://github.com/wenxig/pilinarafuture/commit/a88aaffb105c1b3b582a9ffa82c24dbd079b28bd))
* **ui:** 更换应用图标 ([7c3a0af](https://github.com/wenxig/pilinarafuture/commit/7c3a0afcf4e5af3b31a46e8c024211fa6282f44c))
* **upload:** 从文件选择器按分片读取投稿视频 ([cbd68db](https://github.com/wenxig/pilinarafuture/commit/cbd68db2559af353a26ed6ad01e804f41d8beff3))
* **web:** 接入油猴页面跳转与跨域请求适配器 ([d310e97](https://github.com/wenxig/pilinarafuture/commit/d310e97ae5449f84f9a8a9356b50bf9754ffb138))
* **web:** 通过 Flutter 错误钩子记录浏览器异常 ([bdc6e95](https://github.com/wenxig/pilinarafuture/commit/bdc6e954e87fb6ed78af71ab484d84dce397c3c1))

### Performance Improvements

* **danmaku:** 按覆盖顺序批绘文字图集并复用排版 ([176cb4c](https://github.com/wenxig/pilinarafuture/commit/176cb4ce07a00ada7ce8d796fd4aa2125d126e74))

**请谨慎更新，当前版本为预发布版本，可能包含未完成的功能或兼容性问题**

# [2.4.0-next.1](https://github.com/wenxig/pilinarafuture/compare/2.3.1-next.1...2.4.0-next.1) (2026-12-08)

### Bug Fixes

* **cdn:** 普通地址选择按需读取漫游设置 ([57519cb](https://github.com/wenxig/pilinarafuture/commit/57519cb21a2fc145cc06884ff410017e627b17e0))
* **ci:** 修复 iOS 发布构建的 Xcode 选择和极验补丁 ([7942dca](https://github.com/wenxig/pilinarafuture/commit/7942dca48e4869ac69c05b1a1adcb271aa4dab4c))
* **ci:** 修复 macOS 发布构建复用已打补丁的 Flutter SDK ([a4d0959](https://github.com/wenxig/pilinarafuture/commit/a4d0959d065f48e27f0bbbe2ef38c1e22971ff3b))
* **history:** 兼容 PiliPlay 搜索记录与本地数据包 ([ca1d3c9](https://github.com/wenxig/pilinarafuture/commit/ca1d3c9c294cb46624a27ab0c4b3c48602920d8c))
* **player:** 仅在原生播放器就绪时采样网速 ([6026993](https://github.com/wenxig/pilinarafuture/commit/6026993f31f858e03e024b6ff374b4e2b4ff8a5c))
* **player:** 修复网速组件在 Windows NewLibmpv 构建中的编译错误 ([0e1942b](https://github.com/wenxig/pilinarafuture/commit/0e1942b882b026700da24115c128e6c6ee297607))
* **rules:** 按官方规则处理相对 XPath 与属性条件 ([10f6b16](https://github.com/wenxig/pilinarafuture/commit/10f6b16bc12609c9546278a3afb56ddb16ff7860))
* **rules:** 正确读取 XPath 属性节点值 ([4f1ccb5](https://github.com/wenxig/pilinarafuture/commit/4f1ccb5fc7c472f00dc583977091c98a197f36ee))
* **shorts:** 使用播放请求头并按当前账号获取收藏夹 ([82f4981](https://github.com/wenxig/pilinarafuture/commit/82f498108ba605403b81ca182ca60c5704a597fc))
* **shorts:** 页面关闭后停止筛选并在后台释放播放 ([3bc6333](https://github.com/wenxig/pilinarafuture/commit/3bc6333660fab5c45ac3f623b75a45f3cf69d6eb))
* **theme:** 为苹果平台保留支持侧滑的默认转场 ([701fb17](https://github.com/wenxig/pilinarafuture/commit/701fb17dffe633b512ac679b83cc347189c71d20))
* 修复空降助手问题 ([d6a855b](https://github.com/wenxig/pilinarafuture/commit/d6a855ba07245cf149df752061591dee0507cc78))

### Features

* **ai:** 支持多套接口配置和视频内切换模型 ([15c08cd](https://github.com/wenxig/pilinarafuture/commit/15c08cdcc6c0e1455e6e0ac65fe5682115510abe))
* **article:** 移植专栏阅读设置与听书播放 ([8ab5f06](https://github.com/wenxig/pilinarafuture/commit/8ab5f069cecb25121b00987b3dc279cd4eb7c92e))
* **audio:** 接入智能音量平衡与播放器实时调节 ([92a99d4](https://github.com/wenxig/pilinarafuture/commit/92a99d40366dd57d535bd3e0cb545ec98777c31b))
* **feed:** 推荐流去重并限制同一作者连续出现 ([2f03e8c](https://github.com/wenxig/pilinarafuture/commit/2f03e8c962eccbd2fb7b6505970fc537772b3029))
* **icon:** 图标更新 ([c68ae46](https://github.com/wenxig/pilinarafuture/commit/c68ae465f00f60fcded1fe4fa049b47e43a279db))
* **ios:** 随稳定版发布 AltStore 和 SideStore 订阅源 ([1f78155](https://github.com/wenxig/pilinarafuture/commit/1f7815519ce62d1499b0147b47e7f4f7a4a3e274))
* **nav:** 接入首页快捷导航、横屏底栏和可选推荐预设 ([d1a5929](https://github.com/wenxig/pilinarafuture/commit/d1a5929718581ef622ebf42a43e7c43c969e2a8f))
* **player:** 显示实时网速并记录缓冲与线路切换耗时 ([47863af](https://github.com/wenxig/pilinarafuture/commit/47863af872a95712daa72e5ad6db1c041019596e))
* **reply:** 异步检测评论并侧滑收起命中项 ([1fea2cf](https://github.com/wenxig/pilinarafuture/commit/1fea2cf3ae654693658ebd89f314f373855d4d70))
* **reply:** 添加本地 AI 评论过滤与漏判反馈导出 ([a8f6914](https://github.com/wenxig/pilinarafuture/commit/a8f6914d2d8ef13c29ba671ba912b464202a6960))
* **roaming:** 接入地区解析、台港搜索和番剧备用线路 ([0e29d9d](https://github.com/wenxig/pilinarafuture/commit/0e29d9d66b5046e8ab22e5656a02d4b7f6e05663))
* **rules:** 同步 Kazumi 规则并支持多源搜索与选集 ([9d2b410](https://github.com/wenxig/pilinarafuture/commit/9d2b410d33d6fd3860a467e201f089edef4d5878))
* **settings:** 导出 PiliPlus 兼容配置并识别旧扁平设置 ([35654c3](https://github.com/wenxig/pilinarafuture/commit/35654c3ea1d3a6b06b1822bce47606133d28a574))
* **shorts:** 接入竖屏短视频流、互动和分页评论 ([8caa77a](https://github.com/wenxig/pilinarafuture/commit/8caa77a0cac62c9f9d77707f804c33a40a3654f1))
* **theme:** 支持中英文字体分配和自定义字体启动加载 ([3738f97](https://github.com/wenxig/pilinarafuture/commit/3738f97d92090740a1b0b4aaf20102a50ea748f7))
* **upload:** 支持本地视频分片上传与原创转载投稿 ([e6696ad](https://github.com/wenxig/pilinarafuture/commit/e6696adae3df7608bfcc6e7e3a5f5ec9cd2c7859))
* 接入 RogerMod CDN 并完善 Android 音频混播 ([ae57d88](https://github.com/wenxig/pilinarafuture/commit/ae57d88df3d439d3e395fb02247ba70919be5100))

**请谨慎更新，当前版本为预发布版本，可能包含未完成的功能或兼容性问题**

## [2.3.1-next.1](https://github.com/wenxig/pilinarafuture/compare/2.3.0...2.3.1-next.1) (2026-12-06)

### Bug Fixes

* 修复用户获取问题 ([e76b5b3](https://github.com/wenxig/pilinarafuture/commit/e76b5b3cbc6a1f6948e324126d9f2cd938a17364))

# [2.3.0](https://github.com/wenxig/pilinarafuture/compare/2.2.0...2.3.0) (2026-12-06)

### Bug Fixes

* align Flutter dependencies and patches with 3.50.2 ([f87663c](https://github.com/wenxig/pilinarafuture/commit/f87663c016a54eea2e1b35aa11c20480d124d3c6))
* **android:** load signing properties with the JDK API ([afc2e95](https://github.com/wenxig/pilinarafuture/commit/afc2e95819a6a563de41ceb1fe58da185533abbd))
* migrate file selection and scrolling to updated Flutter APIs ([f69e894](https://github.com/wenxig/pilinarafuture/commit/f69e8948dfbabe5edce9d2fd1ccac99fc2f0c5cb))
* **windows:** pair NewLibmpv with its Direct3D renderer ([71be046](https://github.com/wenxig/pilinarafuture/commit/71be046dedab7bf43fdb0a86ea11365b3d505cb5))

### Features

* 多元化弹幕支持 ([ce2bf1a](https://github.com/wenxig/pilinarafuture/commit/ce2bf1a1b755b67313f6c5341b392710e181e0c0))

# 更新日志

按 Keep a Changelog 的思路编写,留个记录,方便知道每次更新都改了什么,也方便用户查看更新内容.

## [Unreleased]
之后规划的功能和修复会记录在这里,等到正式发布后再移到下面对应的版本里（画饼.

### 同步上游 2.6.2 批次（2026-11-09）

把上游 `1db0d72e4..eca9c04eb`（36 个提交，含上游 2.6.2 更新日志）合进 fork。上游新增：推荐页来源改为 App/Web/PC 可排序多选、桌面推荐页悬浮刷新按钮、评论楼中楼线程树、离线缓存补字幕与章节、直播横屏全屏去底部空白与小窗刷新/弹幕按钮、桌面最小窗口尺寸修正、搜索关键词 `#` 按视频标签筛选、AI 对话中途停止。修复里比较要紧的是音量超过 100% 破音（改走 alimiter 限幅）、DLNA 旧 Lebo 控制地址不被识别、iOS 短信验证码注册不可用，以及播放器 seek 时机重构。本批上游没有删除文件。

fork 自有功能本批全部保留，上游没有实现其中任何一项。上游对播放器 seek API 的重构（移除 `seek()` 与 `isSeek` 参数）、音量 >100% 限幅、离线字幕迁移与推荐源多选改到了 fork 也改过的控制路径上，已按"上游结构 + fork 行为"融合：fork 的双击分向时长接线、两指轻点暂停、音量增强二次确认解锁、桌面最大音量设置、作者专属倍速入口与推荐页滚动行为均不变。

- **Changed 依赖形态**：`dlna_dart` 从 git 源（suconghou/dlna-dart@master）改为上游已发布的 `^0.1.2`；三钉（`connectivity_plus` / `device_info_plus` / `file_picker`）与 Flutter 3.47.9 保持不变。
- **Fixed 文档**：README 的 Flutter 版本描述从 3.47.0 修正为 3.47.9（上一批跟随上游后未同步）。
- 上游 2.6.2 的完整更新说明见其发布页；已裁剪的上游 workflow（含本批被上游修改过的 `linux_x64.yml`）继续保持删除。


## 2.1.6 -[Arcane] - 2026-10-15

更新了！新版本支持主播没开播时也能进房看封面、收发弹幕，UP 主页和官方一致新增入口。缓存这边，从下载面板存的合集会按合集原顺序排列，离线播放也能用缓存下来的片段跳过片头。设置里新增「锁定后禁止重力感应旋转」，iOS 补上了系统画中画。上游这轮更新了番剧多季切换、离线合集分组、我的页可配置卡片、自定义 buvid、转发时同时评论等，桌面端窗口与托盘换成 nativeapi。修的问题里比较要紧的是同视频复用导致的黑屏、开启关键词过滤后综合搜索异常，以及弹幕数与高能进度条互相取消。

### Added
- **未开播直播间进入聊天室**：主播未开播或正在轮播时不再被拦住，可进房看封面、收弹幕、发弹幕，历史记录也能进入；没有播放器时播放区显示封面与「直播未开始」，聊天列表与发送栏保持不变。（#3033）
- **锁定后禁止重力感应旋转**：全屏锁定后横屏视频不再随设备方向左右翻转。播放设置新增独立开关，默认关闭。
- **缓存合集按合集原顺序排列**：从下载面板缓存合集视频时，自动创建的文件夹默认按合集本身的顺序排列，跨会话与重启都成立；文件夹排序菜单新增「按合集顺序」，可在手动排序后恢复，仅在合集文件夹显示。（#360）
- **（上游改动）UP 主页未直播入口**：未开播时在主页内容末端显示「TA现在并没有直播」入口条，点击直达直播间；入口条随内容滚动、不吸底，只在主页 tab 显示。（#3033）
- **（上游改动）iOS 系统画中画**：iOS 15+ 支持小窗播放与切后台自动进入画中画，可在小窗内播放、暂停、切集，直播显示为直播。（#3162）
- **（上游改动）离线缓存补全**：下载的合集内容在离线页按合集聚合，不再散落成单集；缓存时一并保存空降片段，离线播放也能用它跳过片头与赞助。
- **（上游改动）番剧多季切换**：播放页简介面板新增季选择条，多季番剧不用退回搜索页切换，横屏侧栏也会显示分集。
- **（上游改动）「我的」页可配置卡片**：收藏、观看记录、稍后再看、我的订阅可自行选择与排序，原有的卡片设置自动迁移，默认显示不变。
- **（上游改动）自定义 buvid**：推荐设置里可查看、编辑与随机生成 buvid，旧值自动搬运。（#3253）
- **（上游改动）转发时同时评论**：转发动态或文章时可顺手附带一条评论。（#3135）
- **（上游改动）@ 面板置顶归属者**：在谁的评论区或动态下 @ 人时，归属者排在最前，不必先搜关键词。（#3123、#350）
- **（上游改动）未登录也能本地屏蔽**：没有登录也能把用户加入本地屏蔽列表。
- **（上游改动）黑名单管理重构**：分为「本地」与「在线」两个标签页，支持导入导出，未登录时也能维护本地名单。
- **（上游改动）文章页一键跳到评论**。（#3213）
- **（上游改动）直播间细节**：弹幕中主播本人会带标识（#3156）；服务端没有下发分区入口时回落到一份默认分区列表。
- **（上游改动）音频会话切集**：系统音频会话支持上一首/下一首。（#2964）
- **（上游改动）动态与专栏新卡片**：支持新版视频卡与图文卡、大图封面与新版评论样式，遇到新卡片不再报错。

### Changed
- **（上游改动）桌面端窗口与托盘换实现**：Windows/macOS/Linux 的窗口位置与大小恢复、托盘菜单、最小化暂停、退出路径改用 nativeapi，窗口几何落盘加防抖；桌面端缓存目录开始按应用名隔离。
- **（上游改动）番剧与课堂播放接口迁移**：PGC/PUGV 起播改走新的播放地址接口，并新增「不可播放原因」提示。
- **（上游改动）搜索页取消「视频」标签**：相关内容只在「综合」中展示。
- **（上游改动）图片查看器手势调整**：单击返回与双击缩放改为按时间戳区分，触控板平移与缩放更顺手；保存番剧影视封面改为竖版比例，不再被裁成 16:9。
- **（上游改动）截图保存支持快捷键**：截图弹窗按 S 或 Enter 直接保存。（#3101、#3208）
- **（上游改动）收藏夹已满时禁止勾选**：已满的收藏夹置灰并标注「(已满)」。（#3113）
- **（上游改动）直播间只显示亮牌勋章**。（#3155）
- **（上游改动）过滤设置标注作用域**：推荐过滤与分区关键词过滤的说明写明各自作用范围，后者顺带改名。
- **（上游改动）升级到 Flutter 3.47.6 / 3.47.7**，多轮依赖升级，动态页瀑布流组件替换。
- **（上游改动）播放器顶部控制栏改为左中右三槽布局**，标题居中，控件不再溢出。（#3085）

### Fixed
- 修复同视频复用后新页播放器与右侧栏一起消失的黑屏（音频仍在播放）。
- 修复开启关键词过滤后综合搜索的其他分区被误隐藏、删除视频删错条目，以及到末页仍显示「继续加载」。（#353）
- 修复弹幕数与高能进度条同时开启时互相取消，其中一个空白且本页不再恢复。
- 修复合并弹幕开启字号放大后，放大弹幕越过本轨道的部分点不到。
- 修复 SC 卡片的发送时间随每次刷新跳变。
- **（上游改动）** 修复 Android 暂停后画面拉伸与花屏、首页图片在窗口尺寸变化时闪白、搜索反复触发风控验证、Windows 退出全屏后窗口位置上移。（#2685、#2901、#3034、#3106）
- **（上游改动）** 修复收藏夹里失效的视频点击后跳到 UP 主页而不是播放、从视频切到直播后倍速被重置、弹幕速度与实际倍速不符、横屏侧栏无法拖拽关闭、课程与合集侧栏面板显示异常、文章页评论区滚动异常。（#3112、#3136、#3137、#3160）
- **（上游改动）** 修复桌面端画中画窗口比例与位置恢复、漫画封面圆角与合集标题行数、历史记录角标来源。（#2997）

## 2.1.5.1 -[Pearl] - 2026-09-26

这版改动挺杂的。弹幕加了个「人像防挡」，应用内画中画也开了个手动入口。目前AI 对话支持显示思考过程、可调思考强度，设置页和对话界面都按 M3 重做了一遍，往下滑时上下两条控制栏会自己收起来。播放器这边视频参数面板多了音频延迟，全屏顶栏能看当前分 P 的弹幕数。上游这轮更新了综合搜索、醒目留言导出图片、Linux 内嵌网页、Linux/Windows 的链接唤起等。修的问题里比较要紧的是音频中断、小窗缩放写坏记忆、iOS 音量监听把播放类别改掉。

### Added
- **智能防挡**：弹幕自动避开画面中的人物，依赖 B 站下发的视频蒙版（部分视频支持）。播放设置新增「智能防挡」开关，默认关闭。（实现源自上游贡献者 @StarsWhere 的 PR 2948，本 fork 重做了实现方式，分拆了一部分到canvas_danmaku中）
- **应用内画中画手动入口**：视频页与直播间的三点菜单新增「应用内画中画」，不受设置开关约束，全屏状态下也能直接进入。（#308）
- **音频延迟**：播放器三点菜单的视频参数面板在原五项画面参数基础上新增音频延迟（±1000 ms，步进 10 ms），对应 mpv 的 `--audio-delay`，用于补偿蓝牙耳机等设备造成的音画不同步。是否跨视频保留跟随「播放器设置仅对当前生效」开关。（#293）
- **分P弹幕数**：全屏顶栏可显示当前分 P 的弹幕数，多 P 视频下不再只能看到整个稿件的总数。新增独立开关「弹幕数」（默认关，与「观看人数」同排、以空格分隔），统计与高能进度条共用同一次请求。（#305）
- **AI 对话思考过程**：展示模型的推理内容，可在设置里调思考强度（none/minimal/low/medium/high/xhigh/max）；思考块限高时框内滚动、贴底时跟随流式输出。
- **首页背景渐变**：主框架背景可选 colorScheme 渐变，设置项在样式设置里，默认关闭。（#298）
- **动态视频屏蔽**：动态流新增「屏蔽动态视频」开关（默认关），按服务端下发角标识别，仅在非 UP 页过滤顶层动态。（#309）
- （上游改动）综合搜索：「综合」标签同时返回视频、用户、番剧等内容，用户结果支持按屏蔽列表过滤。
- （上游改动）醒目留言可导出为图片。
- （上游改动）支持自定义主题色种子。（#3009）
- （上游改动）桌面端支持保存全部图片。
- （上游改动）Linux 内嵌 WebView：网页、笔记、验证码等从系统浏览器改为内嵌窗口。（#3014）
- （上游改动）Windows 支持通过 bilibili:// 链接唤起应用，Linux 补上 deep link。（#2673、#2931）
- （社区改动）桌面端小窗最小尺寸下调，不再卡在打开时的 280 短边。（#2982）

### Changed
- **AI 设置页按 M3 重做**：输入框与模型选择改用 Filled 形态，模型下拉改为 exposed dropdown，模板列表改为内嵌卡片；思考强度收进「模型配置」卡片内的底部滑块弹窗（拖动只改显示、松手才写入设置）。
- **AI 对话界面**：控制栏随滚动连续平移收起，滚动补偿按实际栏高计算；手指拖拽期间不自动滚动，回看历史时不再被自动拽回底部。
- 播放器三点菜单入口与面板标题由「视频画面参数」更名为「视频参数」，以涵盖新增的音频延迟项。
- （上游改动）播放状态（PlaybackState）全面重构，媒体通知、音频页与进度同步逻辑统一。（#2943、#3024）
- （上游改动）表情包 tooltip 重写，直播间醒目留言卡片改版。
- （上游改动）个人页 tab、搜索建议、搜索历史、搜索电竞条目、App 推荐解析、热门接口 headers 等多处优化。
- （上游改动）升级到 Flutter 3.47.5，Android Gradle Plugin 9.1.0 / Kotlin 2.4.0，多项依赖升级。
- （上游改动）默认硬件解码策略调整。

### Fixed
- 修复 Android 与 iOS 音频中断处理逻辑错误：Android 的 unknown 对应永久失去音频焦点、iOS 的 unknown 对应中断开始，此前两者共用同一套豁免逻辑。（#291）
- 修复系统画中画期间小窗几何计算把缩放下限写回会话记忆，导致退出 PiP 后小窗永久停在最小档的问题。（#316）
- 修复 AI 对话滚到底部时自动滚动与手指拖拽互相抢滚动位置。
- 修复推荐页卡片「昨天」带时刻导致溢出。（#302）
- 修复设置项标题在默认字重下粗细不一致。
- （上游改动）修复 macOS 鼠标中键全屏后点击全部失效（原生全屏过渡与本次按下重叠）。（#2976）
- （上游改动）修复截图保存弹窗未释放图片、以及关闭按钮走错分支。（#3017）
- （上游改动）修复 iOS 注册音量监听会覆写 AVAudioSession 类别，导致播放类别变成 ambient。（#3039）
- （上游改动）修复 Android 12+ 域名验证导致的 App 内链接行为异常。（#2909）
- （上游改动）修复播放、直播、动态、搜索相关的一系列问题。（#2761、#2949、#2950、#2956、#2963、#2966、#2971、#3005、#3066）
- （社区改动）修复 Linux 端网页相关的问题。（#3016、#3050、#3059、#3063）

## 2.1.3 -[Remielle] - 2026-09-10

本版的重点是**后台自动只听音频**——进入后台 10 秒自动断开视频流只保留声音，回到前台自动恢复画面。视频播放器新增**画面参数调节面板**（亮度、对比度、饱和度、伽马、色相），AI 对话补全了 Markdown 渲染全面修复。评论输入框支持 LaTeX 转 Unicode，定时关机终于会报时了。Side 项目重构了直播弹幕屏蔽的实现，删掉了大量冗余代码。同时修复了一批弹窗字体、小窗手势、看完人数残留等问题。

### Added
- **后台自动只听音频**：进入后台或息屏 10 秒后自动切开视频轨道只保留音频，回到前台恢复画面。设有独立开关（默认关，父开关是后台播放），手动标记为纯音频的视频不触发，PiP 开启时保持画面不切入只听，回到前台按当前进度通过 playerInit 稳定恢复画面，直播走 queryLiveUrl。
- **视频画面参数调节面板**：播放器三点菜单中新增画面参数入口，支持亮度、对比度、饱和度、伽马、色相五项调节，可实时预览效果，参数持久化保存。（#273）
- AI 视频助手小屏紧凑布局：手表/小折叠屏等窄高设备自动压缩间距与控件密度，保持可读性。（#284）
- （上游改动）评论输入框新增 LaTeX 转 Unicode：输入 LaTeX 公式自动渲染为 Unicode 字符，支持矩阵、分式、根号等常见语法。（#2792）
- （上游改动）定时关机显示剩余时间：视频页顶部、音频页面和直播全屏头部均显示定时关机倒计时，菜单项也同步展示剩余时间。（#2461）
- （上游改动）收藏夹支持翻页排序：收藏夹内可按收藏时间升/降序排列，方便管理大量收藏。
- （上游改动）分组关注列表支持排序：关注分组列表可选择按"最近关注"或"最常访问"排序。（#2772）
- （上游改动）Linux 端接入桌面 WebView，网页功能从系统浏览器升级为内嵌窗口。（#2843）
- （社区改动）推荐流过滤新增 UP 名称关键词：可在推荐过滤设置中添加 UP 名称关键词，按 UP 名字屏蔽不想要的推荐视频。
- （社区改动）定时关机显示剩余总时长。（#2461）
- （社区改动）Android 音频页接入音量均衡，听视频页与视频页音量输出一致。（#2598）

### Changed
- **直播弹幕屏蔽重构**：删除了大量冗余代码（－347 行），屏蔽规则/屏蔽用户列表改为直接复用视频侧的实现，避免两套独立维护的数据结构。
- **音频恢复状态机简化**：去掉分段状态监听（导入/跳转/文件解析监听），改为统一保底重开路径，代码行数减少一半。
- 列表编辑弹窗保存交互完善：增加焦点检测与未修正项校验，保存被拦截时给出明确提示。
- （上游改动）评论区 gRPC API 从字段分页迁移到游标分页，对齐 B 站最新协议。
- （上游改动）发布面板统一重构：动态、回复、私信等输入面板统一内部结构，优化空间与 FocusNode 管理。
- （上游改动）直播弹幕消息数量限制与截断，避免 OOM。
- （上游改动）UID 偏移量修正、AppFontWeight 优化。
- （上游改动）dyndio 预览与组件多项优化：点赞、转发、话题标签等。

### Fixed
- 修复 AI 视频助手在深色模式下 Markdown 渲染异常（h4-h6、表格、引用块等文字不可见）：为全部 14 个自定义 TextStyle 添加 `inherit: false`，切断 deep dark theme 样式残留。（#283）
- 修复弹窗面板（收藏/投币等）未正确继承设置字体的问题：Theme.of 被 material_ui 覆盖后失效，改为从外层 Material 继承。
- 修复收起顶部控制栏后观看人数行残留高度的问题：添加不可见占位行保持布局稳定。（#271）
- 修复小窗手势与控制按钮竞争：缩放/拖动手势改用 GestureDetector 全权控制，移除与 onTap/onDoubleTap 共享的 ScaleGestureRecognizer 路径。
- 修复 Android 应用内 WebView 遇到非 https 链接报错的问题。（dom, #2638）
- 修复 Linux 端二次启动打开新实例而不是激活已有窗口：GApplication 生命周期注册首次窗口后，重复调用自动激活已存在的窗口。（#2884）
- 修复注销账号后未被持久清除的问题：登出账号从持久化列表中移除，重启后不再显示已删除的账号。（#2797）
- 修复 SponsorBlock 部分请求的 Cookie 没有绑定到请求账号的问题。（#2794）
- （上游改动）修复视频画质可用性判断、文章页面布局、WebView 导航、评论楼中楼等多项问题。
- （社区改动）修复弹幕下载并发过高导致 OOM 的问题，限制同时下载数。（#2800）
- （社区改动）修复自定义字体在字体设置页的默认字重显示不正确。（#2787）
- （社区改动）修复部分场景下的举报信息显示异常。（#2771）


## 2.1.2 -[Nihilux] - 2026-08-30

本版的重头戏是**自定义字体系统重构**：支持一次导入多套字体、识别 ttc 字体集合，字体名直接取自文件内部名称，选字更直观。同时给桌面端补齐了**系统媒体控制**：Windows 接入 SMTC、Linux 接入 MPRIS(感觉可能不是很完善，等上游那个PR吧)，在系统媒体面板里就能切歌切集。直播间可以佩戴粉丝勋章了，备注昵称也支持替换显示。另外修复了一批暗色主题、音频焦点、小窗适配和字体迁移问题。

### Added
- **自定义字体系统重构**：导入池支持多套字体同时管理，按内容哈希自动去重，重复导入同一文件不再占用空间；字体名读取字体文件内部名称（支持中文名/字重区分），非字体文件自动回落文件名。
- **弹幕字体并入统一字体池**：弹幕字体与应用字体共用一套导入池，不再维护独立目录；移除正在使用的字体时立即回落，不会留下指向已删字体的设置。
- **Windows 系统媒体控制（SMTC）**：播放视频/音频时接入系统媒体传输控制，支持播放/暂停、上一集/下一集、快进/快退，封面本地加载优先。（#251）
- **Linux 系统媒体控制（MPRIS）**：接入 audio_service_mpris，支持进度拖动、随机/循环/倍速，桌面环境自动拉取封面。
- **直播间粉丝勋章佩戴**：输入面板新增粉丝勋章按钮，MD3E 风格底部面板展示勋章列表，支持佩戴/取消佩戴，自动分页加载。（#266）
- **备注替换昵称**：新增全局开关，开启后备注首行替换原昵称显示，覆盖视频卡片、评论区、动态、关注列表、播放页等 13 处名字位；外发内容、持久化数据、他人内容均保留原昵称。
- **楼中楼评论默认排序独立设置**：二级评论可单独设置排序方式，未设置时回退到主楼设置，互不影响。（#250）
- 字体设置页布局优化：选择器改为 M3 菜单（选中高亮+圆角），行高紧凑，导入/删除按钮与下拉对齐。
- （上游改动）自定义字体设置页：支持按需导入 ttf/otf/ttc 字体，含字体库预编译支持。
- （上游改动）支持了Android 文档提供器（DocumentProvider）：文件管理器中直接浏览应用缓存/下载目录。
- （上游改动）分 P 列表显示分集序号。
- （上游改动）桌面端图片保存对话框新增“复制”按钮。
- （上游改动）移动端下载条目菜单新增“复制缓存路径”。
- （社区改动）Wi-Fi 与蜂窝网络的默认编码格式可分别设置，Wi-Fi 用更高码率、蜂窝用省流量编码。（#2571）
- （社区改动）二级评论新增独立排序设置（设置-其他设置-二级评论展示），默认按时间排序，避免热度排序下对话链断裂。（#2655）
- （社区改动）macOS 推荐页支持 Command+R 刷新。（#2537）
- （社区改动）播放设置新增流损坏自动恢复：连接断开时自动重连，NAL 损坏自动刷新播放器（5 秒节流）。（#2446）

### Changed
- **全量迁移 flutter/material → material_ui**：修复暗色模式下“我的”界面卡片标题不可见等 23 处 fork 独有文件的主题读取问题。
- **字体加载改用 dart:ui loadFontFromList**：支持 ttc 字体集合，去除 services 依赖；字体族名改为纯 ASCII 哈希命名，避免与 Flutter 字体包名冲突。
- 观看人数行改为几何平移贴合标题行框下沿，恢复与原版一致的边距，不再影响标题原始位置。
- 音频焦点处理重构：播放/暂停所有入口统一走底层播放路径，双击中间、底部按钮、键盘空格均参与焦点生命周期；允许同时播放时对竞品以 GAIN 抢焦点的情况也保持豁免。
- HyperOS 4 小窗异常 padding 修复改用相对阈值：独立检测顶部/底部异常，不再因单侧异常而跳过修复。
- （上游改动）升级 Flutter 到 3.47.2，多项依赖升级。
- （上游改动）多处 UI 优化：主题样式、设置文字样式、弹窗、下拉菜单去下划线、投票卡片等。
- （上游改动）回复/举报对话框内容检查重构，非法内容检测更完善。
- （上游改动）下载条目支持 bcc 字幕扩展名。

### Fixed
- 修复字体升级迁移白屏：字体族名含 `/`、空格、中文与 Flutter 字体包名约定冲突，改为纯 ASCII 哈希命名后修复。
- 修复字体导入 loading 不消失：SmartDialog 关闭目标修正为 loading 层。
- 修复切换字体需点两次才生效：选中即反馈，装载在后台完成。
- 修复 Windows SMTC 封面不显示：Windows 媒体弹窗不加载 WebP，改用 jpg 变体。
- 修复 Windows SMTC 从未启用：补调 setupServiceLocator 打通初始化链路。
- 修复 Windows 安装器与 PiliPlus 冲突：AppId 改为独立 UUID，避免安装目录被重定向、卸载注册表互相覆盖。
- 修复合并上游引入的 BiliDocumentsProvider/Utils 包名与 provider authorities（piliplus→pilinara）。
- 修复预测性返回动画相关 Flutter 补丁构建问题。
- （上游改动）修复主页布局、播放器流损坏、回复排序等问题。
- （社区改动）修复 Star History 图表显示异常。（#2557）
- （社区改动）修复下载搜索接口 apiType 使用错误。（#2697）
- （社区改动）修复登出操作选中的账号问题。（#2666）
- （社区改动）修复绑定 WebDAV 客户端未跟随当前设置的问题。（#2667）
- （社区改动）修复应用内 WebView 加载异常。（#2713）

## 2.1.0.2 -[Snezhnaya] - 2026-08-14

本版把重心放在播放体验上：应用内小窗迎来大改版（收起/展开动画、记住位置、捏合/滚轮缩放、直播控制栏），倍速锁定升级为“上滑锁定”，弹幕合并更快也更可控，专栏终于可以投币了。网络不好时可以自定义视频 CDN 域名、按区域挑节点并测速。同时修复了一批小窗、画质、字幕和键盘控制相关问题。

### Added
- **自定义视频 CDN 域名与区域节点选择**：视频设置新增 CDN 节点选择器，可自定义视频 CDN 域名、按区域挑选节点，并支持测速对比延迟。
- **应用内小窗增强**：新增收起/展开过渡动画；记住拖动位置与缩放档位；支持双指捏合（移动端）和滚轮（桌面端）连续缩放；双指缩放支持旋转画面，松手自动吸附直角；直播小窗新增底部控制栏（播放/暂停/刷新），直播卡死时可直接在小窗内自救。
- **倍速上滑锁定**：长按倍速时上滑越线即可锁定，无需一直按着；锁定阈值改为按播放器实际高度自适应，降低误触发。
- **合并弹幕字号随数量放大新增总开关**：关闭后合并弹幕与普通弹幕字号一致。
- **专栏支持投币**，图标与视频投币保持一致。
- 全屏锁定按钮可设置显示在右侧，方便单手操作。（#230）
- “我的”界面历史/稍后再看卡片进度支持显示总时长。
- 桌面端视频/音频分享对话框也显示“分享视频”选项，点击复制标题+UP主+链接。
- **平板端键盘控制**：ESC 全平台返回生效，外接键盘可直接返回上一页；视频页支持方向键/PgUp/PgDn 滚动，长按连续滚动。
- （上游改动）评论/动态新增表情选择。
- （上游改动）文本换行时支持显示省略号。
- （上游改动）直播超级聊天卡片显示开始时间。
- （社区改动）视频小窗同视频复用并统一 heroTag，从外部入口打开小窗中正在播放的视频不再重复加载。
- （社区改动）macOS 修复标题栏透明/不透明相关问题，恢复不透明标题栏。（#2448，#2534）
- （社区改动）iPadOS 导航栏避开窗口控制按钮，避免被遮挡。（#2482）
- （社区改动）弹幕不透明度/字号可调档位增加，微调更精细。（#2452）
- （社区改动）历史记录支持从录制账号的播放进度恢复。（#2458）
- （社区改动）README 补充 Arch Linux AUR 安装方式（pilinara / pilinara-bin）。
- （社区改动）直播推荐列表新增反馈功能，可对直播流进行反馈。（#2456）
- （社区改动）下载缓存复用 HTTP 客户端，缓存性能提升。（#2473）
- （社区改动）修复远程菜单中未知 scheme 及常显打开菜单的问题。（#2474）

### Changed
- **弹幕合并性能优化**：词频预计算、同步热路径、播放头驱动的有界预取，缩短首屏弹幕延迟，下载并发也更合理。
- 应用内小窗按钮触控目标参照系统 PiP 分级，竖屏窄窗下自动收缩不溢出；缩放上限统一至 0.95×短边，双击档位与捏合/滚轮上限一致。
- 小窗默认尺寸按设备分档；屏幕旋转或窗口缩放后自动钳回屏幕内，不再停在越界位置。
- 全屏切换画质逻辑优化：播放器内改画质按场景写回，全屏改画质不再误写半屏默认画质；自动切全屏只升不降，减少闪屏。
- 本地缓存导入导出逻辑优化，弹幕过滤规则不再单独提供导入导出。
- （上游改动）升级 Flutter 到 3.47.0，多项依赖升级。
- （上游改动）Android target SDK 升级到 37。
- （上游改动）Windows 端禁用 Impeller 渲染，提升兼容性。
- （上游改动）刷新指示器重构并新增 Flutter 补丁，拖动范围优化。
- （上游改动）文本选择组件从 SelectableText 迁移到 SelectionArea，桌面端右键菜单更完善。
- （上游改动）多处 UI 优化：主题样式、设置滑块、图片查看器、滚动行为、iOS 动画、跑马灯等。
- （上游改动）评论/动态风控检测结果对话框优化。（#2501）
- （上游改动）首页推荐过滤不可播放的充电视频。

### Fixed
- 修复无痕模式下 CC 字幕消失的问题。（#228）
- 修复关闭进度预览时播放器灰屏的问题。
- 修复悬停播放器时滚轮连带滚动页面、视频被收起的问题。
- 修复画面平移后没有还原按钮的问题。
- 修复应用内小窗多个问题：小窗与视频页共享播放器 GlobalKey 导致偶发播放器失效；按 X 关闭后返回视频页黑屏；小窗恢复后控制栏状态卡“打开”导致高能条延迟与首点失效；持有直播小窗时点击视频导致后台继续播放；直播小窗恢复后元数据缺失（切换路线灰屏、开播时长不显示、投屏失效）；小窗恢复后被遗弃的旧直播 controller 泄漏（弹幕连接、媒体通知残留）。
- 修复弹幕合并时空弹幕分片阻塞前段合并、整个视频无弹幕的问题。（#217）
- 修复倍速锁定提示 toast 高度跳变与淡出时速度值突变。
- 修复专栏投币未补传 upid 的问题。
- 修复应用内 WebView 遇到非 http(s) 链接报 ERR_UNKNOWN_URL_SCHEME 的问题。（#2454）
- 修复预测性返回动画 bug（新增 Flutter 补丁）。
- （上游改动）修复主页动态角标刷新、楼中楼评论排序、深色主题背景色等问题。（#2485，#2491，#2494）
- （上游改动）修复回复 UP 标签、图片保存圆角、菜单内搜索、主题切换、状态栏亮度、视频进度条渲染等细节问题。
- （社区改动）修复画中画窗口缩放动画不同步及双击偏移问题。
- （社区改动）修复直播小窗双击缩放后窗口位置异常的问题。


## 2.1.0.1 -[Himeko] - 2026-07-13（合并版，含 2.0.9.2 内容）

### Added
- **双语字幕**：支持主字幕和副字幕同时显示，字幕选择面板改为主/副双栏；只有一条字幕时保留旧版单列菜单。
- **副字幕样式设置**：副字幕可独立调整字号、全屏字号、字重、描边和背景不透明度，并支持调整主副字幕间距。
- **播放器进度预览增强**：桌面端进度条新增悬停预览和反馈，移动端拖动预览体验同步优化。
- **界面 UI 优化**：弹出菜单、弹窗、图片网格、下载页等界面样式刷新，符合 MD3E 设计规范，提升视觉一致性和交互体验。
- **下载页继续播放与多选导出**：已缓存视频支持从下载页快速继续播放上次播放的视频，也支持导出选中的下载条目。（#151）
- **过滤系统增强**：动态页面新增 UP 主本人评论和置顶评论的豁免，同时重构屏蔽优先级，提升黑名单和商单屏蔽的优先级，减少误屏蔽。
- **SponsorBlock**：新增“快进到片段中间时跳过”设置，手动拖动进度进入片段时也能自动跳过。该功能默认关闭，可到设置中开启。（#179）
- **直播间 DLNA 投屏**：直播页新增 DLNA 投屏入口，并优先使用 HLS 播放源提升兼容性。
- 视频播放器顶部新增电池充电状态显示，并可随系统充电状态变化更新。
- 播放设置新增“手动切集后显示播放控件”选项，手动切换上一集、下一集或分集列表后可保留控制栏。（#188）
- 搜索支持 b23.tv 短链，输入短链可直接跳转对应视频。
- （社区改动）新增第三方网页登录；点赞、投币在 Cookie-only 情况下增加 fallback。
- （上游改动）动态支持表态和话题折叠展示，评论区支持投票卡片。
- （社区改动）新增当前页面刷新设置，并扩大 UP 主信息区域点击范围。
- （上游改动）专栏和图文选择支持跨行选择。（#2437）
- （上游改动）直播间会记住上次选择的流、格式、码率和地址。

### Changed
- AI 接口地址按用户填写的版本路径使用，不再自动拼接 `/v1`；请求失败时会显示实际请求 URL，并写入错误日志。
- 应用内小窗不再显示字幕，避免双语字幕挤占小窗画面；系统 PiP 保持原行为。
- 全屏字幕默认字号调整为 110%，副字幕默认字号更适合双语显示。
- 评论和请求中的风控通过提示改为非阻塞提示，减少操作打断。
- 下载缓存初始化方式调整，提升与原版共存时的兼容性。（#150）
- 弹出菜单、弹窗、图片网格、下载页等界面样式刷新，选中状态颜色与系统主题更一致。
- （上游改动）字幕导出支持 JSON、WEBVTT、SRT 格式，文件名会带上 UP 主信息，保存格式选择更直接。
- （上游改动）视频简介面板、展开动画和手势交互优化，标题、UP 主信息和标签区域操作更顺畅。
- （上游改动）视频页头部、热搜头部、动态详情页桌面布局和多处列表网格排版优化。
- （上游改动）动态 UP 列表、动态详情刷新控制器、嵌套滚动和进度条相关逻辑优化。
- （上游改动）直播封面显示、Opus 内容、表情 HTML 解析、点赞按钮和投票卡片样式优化。
- （上游改动）搜索页、直播间、动态发布页面和直播竖屏识别等细节优化。
- （上游改动）默认 Android 硬解码设置更新，桌面端按需设置亮度。
- （上游改动）图标资源和多处 UI 资源优化，减少图片资源使用。（#2426）
- （上游改动）升级 Flutter 到 3.44.6，并更新多项依赖。

### Fixed
- 修复切换分 P、换视频或播放本地缓存时副字幕轨道残留，导致字幕选择互相干扰的问题。
- 修复 AI 流式响应异常时可能只显示空回复、不提示失败原因的问题。
- 修复升级后默认视频编解码偏好可能被覆盖的问题。（#2444）
- 修复小窗和主播放器状态不同步、旧视频页面 owner 释放异常、关闭后媒体会话残留等问题。
- 修复返回上一视频时共享播放器被暂停的问题。
- 修复视频画质重载判断使用请求画质导致重复或错误重载的问题。（#167）
- 修复竖屏锁定后仍可能自动旋转的问题。（#156）
- 修复富文本输入和输入法远端值同步异常的问题。（#158）
- 修复下载集合使用自定义标题时识别异常的问题。（#161）
- （上游改动）修复 RichTextField 桌面端文本替换和删除相关问题。
- （上游改动）修复视频结尾附近点击播放按钮不能按“重新播放”处理的问题。
- （上游改动）修复三连被中断后仍继续执行的问题。
- （上游改动）回退 WebView UA 相关改动。
- （上游改动）精简 Linux x64 构建依赖，改善构建流程。（#2441）


## 2.0.9.2 -[Himeko] - 2026-07-11（预发布，未正式发布）

### Added
- **播放器进度预览增强**：桌面端进度条新增悬停预览和反馈，移动端拖动预览体验同步优化。
- **界面 UI 优化**：弹出菜单、弹窗、图片网格、下载页等界面样式刷新，符合 MD3E 设计规范，提升视觉一致性和交互体验。
- **下载页继续播放与多选导出**：已缓存视频支持从下载页快速继续播放上次播放的视频，也支持导出选中的下载条目。（#151）
- **过滤系统增强**：动态页面新增UP主本人评论和置顶评论的豁免同时重构屏蔽优先级，提升黑名单和商单屏蔽的优先级，减少误屏蔽。
- **SponsorBlock**：新增“快进到片段中间时跳过”设置，手动拖动进度进入片段时也能自动跳过。该功能默认关闭，可到设置中开启。（#179）
- **直播间 DLNA 投屏**：直播页新增 DLNA 投屏入口，并优先使用 HLS 播放源提升兼容性。
- 视频播放器顶部新增电池充电状态显示，并可随系统充电状态变化更新。
- 播放设置新增“手动切集后显示播放控件”选项，手动切换上一集、下一集或分集列表后可保留控制栏。（#188）
- 搜索支持 b23.tv 短链，输入短链可直接跳转对应视频。
- （社区改动）新增第三方网页登录；点赞、投币在 Cookie-only 情况下增加 fallback。
- （上游改动）动态支持表态和话题折叠展示，评论区支持投票卡片。
- （社区改动）新增当前页面刷新设置，并扩大 UP 主信息区域点击范围。
- （上游改动）专栏和图文选择支持跨行选择。（#2437）
- （上游改动）直播间会记住上次选择的流、格式、码率和地址。

### Changed
- 评论和请求中的风控通过提示改为非阻塞提示，减少操作打断。
- 下载缓存初始化方式调整，提升与原版共存时的兼容性。（#150）
- （上游改动）视频页头部、热搜头部、动态详情页桌面布局和多处列表网格排版优化。
- （上游改动）动态 UP 列表、动态详情刷新控制器、嵌套滚动和进度条相关逻辑优化。
- （上游改动）直播封面显示、Opus 内容、表情 HTML 解析、点赞按钮和投票卡片样式优化。
- （上游改动）默认 Android 硬解码设置更新，桌面端按需设置亮度。
- （上游改动）图标资源和多处 UI 资源优化，减少图片资源使用。（#2426）
- （上游改动）升级 Flutter 到 3.44.5，并更新多项依赖。

### Fixed
- 修复小窗和主播放器状态不同步、旧视频页面 owner 释放异常、关闭后媒体会话残留等问题。
- 修复返回上一视频时共享播放器被暂停的问题。
- 修复视频画质重载判断使用请求画质导致重复或错误重载的问题。（#167）
- 修复竖屏锁定后仍可能自动旋转的问题。（#156）
- 修复富文本输入和输入法远端值同步异常的问题。（#158）
- 修复下载集合使用自定义标题时识别异常的问题。（#161）
- （上游改动）修复 RichTextField 桌面端文本替换和删除相关问题。
- （上游改动）修复视频结尾附近点击播放按钮不能按“重新播放”处理的问题。
- （上游改动）修复三连被中断后仍继续执行的问题。
- （上游改动）回退 WebView UA 相关改动。
- （上游改动）精简 Linux x64 构建依赖，改善构建流程。（#2441）


## 2.0.9.1 -[Mydeimos] - 2026-06-15

### Added
- **首页推荐流合并模式**：新增 App+Web 推荐流合并显示选项，可在设置中切换，重启后生效。
- （上游改动）直播间支持切换流/格式/码率/地址。
- （上游改动）新增自定义缓冲区大小设置。（社区贡献，#2370）
- （上游改动）新增自定义播放器音量和最大音量范围设置。（#2199，#2358）
- （上游改动）登录时新增 Cookie 有效性验证。
- （上游改动）极验全屏弹窗优化。（社区贡献，#2385）

### Changed
- **弹幕密度高能进度条改用高斯核算法**，优化稀疏弹幕下的曲线平滑度，提升数据缺失时的可用性。
- 直播弹幕输入框回车行为改为发送而非换行。
- 选择推荐模式对话框添加重启生效提示。
- （上游改动）优化视频和直播页 UI，改善弹幕发送和播放器焦点逻辑。
- （上游改动）音频缓冲配置优化。
- （上游改动）富文本输入框更新，图标优化。
- （上游改动）登出和主页逻辑优化。
- （上游改动）依赖升级（含 Flutter 3.44.2）。

### Fixed
- 修复切换分P、合集视频时误用旧播放进度的问题。
- 修复缓存视频在通知栏无法切换上下集的问题。
- 修复换源期间自动心跳污染新视频进度的问题。
- 修复小窗（PiP）模式下通知栏控制失效、上下集按钮消失的问题。
- 修复小窗恢复后分段进度条、高能进度条和 SponsorBlock 失效的问题。
- 修复从列表点击小窗正在播放的视频时后台继续播放的问题。
- 修复关闭自动播放时从小窗恢复到视频页显示封面但声音在播放的问题。
- （上游改动）修复动态解析、视频进度、RichTextField 文本替换和选择等多个问题。（#2305，#2308，#2342，#2350，#2351，#2365，#2374，#2378，#2386）
- （上游改动）修复开发者构建问题。
- （社区贡献）修复字幕和视频截图相关问题。（#2364）
- （社区贡献）修复所有音乐成就相关问题。（#2363）

## 2.0.8.1 -[Mydeimos] - 2026-06-05（预发布，未正式发布）

### Added
- 下载页新增文件夹缓存删除选项，支持删除单个视频或整个合集的缓存文件，含智能确认对话框展示文件大小。
- （上游改动）画中画（PiP）新增快进/快退按钮，可通过 PiP 内控制按钮直接跳转。（#2251）
- （上游改动）浮动操作按钮（FAB）动画扩展至动态话题、关注、UP 主专栏/视频、评论等多个页面。（#2265）

### Changed
- **Android 原生代码重构**：JNI 层从 Kotlin 迁移到 Java + jnigen binding，引入 AndroidHelper/MediaHelper 架构。（社区贡献，#2244）
- 缓存管理器重构，优化图片缓存和下载缓存的依赖管理。（社区贡献，#2266）
- 日志系统重构，简化日志处理和存储逻辑。（社区贡献，#2216）
- 改用静态弹出菜单定位，避免布局异常导致的定位问题。
- （上游改动）画中画功能整体重构，优化 PiP 操作逻辑和生命周期管理。
- （上游改动）Android 系统栏处理从自定义 MethodChannel 方案改为 Flutter 补丁方案，减少原生代码维护负担。
- （上游改动）发布页面 UI 和逻辑优化。
- （上游改动）视频底栏弹窗优化，改善 FractionallySizedBox 和页面工具逻辑。
- （上游改动）聊天消息展示优化。（#2292）
- （上游改动）图片网格组件优化。
- （上游改动）依赖升级。
- （社区贡献）Windows 平台 Win32 API 优化。（#2246）
- （社区贡献）账号切换描述文案优化。（#2280）
- （社区贡献）Java 层代码优化，移除 volatile 等不必要修饰。（#2255）

### Fixed
- 修正缓存视频导出目录结构，保留 c_{cid} 层级与官方一致。（#132）
- （上游改动）修复协议跳转相关问题。（#2233）
- （上游改动）修复主控制器相关问题。（#2226）
- （上游改动）修复 Opus 专栏解析和投票模型问题。
- （上游改动）修复投币页面相关问题。（#2295）
- （上游改动）修复开发者构建问题。
- （社区贡献）修复 Hive 缓存文件残留问题。（#2276）

## 2.0.7.4 -[Hyacinthia] - 2026-05-26

### Added
- 分段进度条开关状态持久化，跟随临时播放器设置保存。（#123）
- 图片长按/右键菜单添加「复制图片」功能。
- AI 对话新增无字幕柔性降级策略：无字幕时禁用模板分析按钮并 toast 引导，注入警告占位提示，System Prompt 新增无字幕兜底规则。
- 下载页支持导出离线缓存视频到公共 Download 目录，支持单个导出和批量多选，带字节级进度追踪，智能差异检测跳过未变更文件。（仅 Android）
- 系统媒体控制（通知栏/锁屏）动态显示上一集/下一集按钮，根据当前是否为多P/合集/播放列表自动调整布局。
- 动态详情页获取全文后回调更新列表数据，临时解决动态显示"undefined"的问题。（#117）
- 支持自动侧边栏切换，支持配置宽度阈值。（#124）

### Changed
- 弹幕合并性能优化：IPC 序列化改用 Protobuf 二进制格式、按模式分区活跃聚类减少搜索空间、O(1) 精确匹配查找大幅减少循环次数。
- （上游改动）播放器手势和亮度/音量调节优化。（#2134）
- （上游改动）投币功能重构优化，抽象 triple_mixin 复用逻辑。
- （上游改动）播放器新增自定义倾斜角度阈值设置。（#2140）
- （上游改动）发布动态/评论/弹幕增加发布节流防抖。（#2152）
- （上游改动）LayoutBuilder 从本地 patch 迁移为 Flutter 补丁方案。
- （上游改动）UP 主空间头部信息优化，页面切换过渡动画优化。
- （上游改动）升级 Flutter SDK 至 3.44.0，多项依赖升级。

### Fixed
- 修复全屏切换画质相关问题：返回视频页后全屏加载错误视频（didPopNext 未重注册回调）、切换画质时跳过正在请求中的视频防止加载上一个视频。
- 修复全屏切换时系统栏不隐藏，以及 resume 时系统栏错误显示而非隐藏的问题。
- 撤回上游自定义 MethodChannel 临时方案，改用 Flutter issue 中建议的官方 workaround。
- 修复动态列表 API 返回"undefined"文本时触发全文请求，修复首行换行动态显示异常，移除上游重复的 linkFolded 检测逻辑。
- （上游改动）修复 Opus 专栏 nullType 处理异常。（#2148）
- （上游改动）修复直播间自定义表情消息类型未处理。（#2196）
- （上游改动）修复收藏夹收藏/新建文件夹 toast 提示。
- （上游改动）修复投币页面相关问题。（#2192）
- （上游改动）修复播放器 setEnabledSystemUIMode 相关问题。
- （上游改动）修复 LayoutBuilder 补丁相关问题。（#2171）
- （上游改动）推荐流优化。（#2208）
- （上游改动）修复 #2209。
- 适配上游依赖更新的 breaking changes。

## 2.0.7.3 -[Helektra] - 2026-05-16

### Added
- **收藏夹/分P/合集支持随机播放**：播放列表新增三态切换（顺序/倒序/随机），收藏夹随机模式通过随机挑页 + Fisher-Yates 洗牌实现，分P/合集直接本地洗牌，随机模式下播完不循环。（#114）
- AI 设置页模板自动同步内置模板内容变更（同名模板 prompt 不同则更新），新增「恢复默认」按钮一键重置为内置模板。
- （社区贡献）动态支持投票 URI 跳转。（#2105）

### Changed
- AI 对话系统架构重构：引入通用问答/视频分析双模式，用动态系统提示词替代单一 Prompt；视频字幕以静态 system message 注入顶部触发 prefix caching；状态跃迁时截断旧对话历史，UI 插入分割线视觉隔离；字幕过长阈值从 10 万字调整为 2 万字。
- AI 对话输入框替换为自定义 RichTextField，与直播间弹幕输入框行为一致，改善手机端输入体验。
- （上游改动）播放器手势识别器改进，水平滑动灵敏度优化，移除图片动画检查。
- （上游改动）文字选择补丁改进。（#2106）
- （上游改动）图像动画补丁添加。（#2107）

### Fixed
- 修复 AI 对话多个问题：手机端软键盘换行误触发弹幕输入框、时间戳正则匹配错误、输入焦点管理不佳等，整体交互体验大幅改善。
- 修复画中画（PiP）多个问题：预测性返回手势下 PopScope 注册到错误 route 导致小窗不触发、dispose 时未兜底检查重试状态导致后台播放、视频上下文 key 替代实例比较修复生命周期判断、SponsorBlock 监听器未同步清除等。
- 修复随机模式下插入位置越界崩溃。
- 修复跨视频/分P切换时画质缓存未重置，导致半屏清晰度不跟随设置的问题。
- 修复下载页 HttpError 组件 isSliver 属性错误。
- （上游改动）修复资源路径相关问题。（#2112）
- （社区贡献）PGC 剧集标题、ColorScheme、mpv API 版本、日志处理、下载等多项细节优化。（#2100）

## 2.0.7.2 -[Helektra] - 2026-05-14

### Added
- **全新 AI 字幕分析功能**：视频详情页可对当前视频字幕发起 AI 多轮对话分析，支持自定义 OpenAI 兼容 API 地址和模型，含时间戳跳转、模板预设、对话持久化等。AI 设置页新增总开关，可控制视频详情页 AI 按钮是否显示，默认关。
- 尝试支持了直播心跳功能，支持粉丝团亲密度积累。
- 搜索结果新增客户端本地关键词过滤，支持对搜索结果按关键词包含和排除的选择
- 搜索目前也支持应用推荐过滤器（只过滤标题和用户），彻底拜托你屏蔽的内容。
- 新增半屏默认画质设置，支持半屏和全屏各自独立选择画质。
- 新增"显示视频推荐理由"设置项，默认开启，关闭后可以关闭首页视频卡片的“已关注”显示。
- 新增投币页面显示当天已获取的经验数与上限。（#103）

### Changed
- （上游改动）播放器手势处理优化：移除主页长按阈值限制（#2075），改进鼠标交互和手势识别逻辑，直播间的双击/缩放等手势行为调整。
- （上游改动）桌面端 UI 缩放适配修正，视频/直播页窗口模式判断逻辑优化。（#2002）
- （上游改动）直播房间进出时播放器状态刷新逻辑优化。
- （上游改动）视频尺寸判断为竖屏时触发动画过渡。
- （上游改动）多项细节优化，涉及收藏搜索、进度条、骨架屏、下载页等。（#2032）
- （上游改动）依赖升级。

### Fixed
- 修复画中画（PiP）相关多个问题：跨视频竞态导致小窗异常、部分场景视频页返回时小窗无法启动、关闭小窗后残留等。
- 修复全屏切换画质崩溃及画质匹配逻辑，修复全屏切画质跳到旧视频、半屏 fallback 时 UI 显示不一致的问题，全屏画质切换回调跳过直播场景。
- 修复搜索页"继续加载"按钮卡死、下滑加载过快、过滤结果为空时无法继续加载的问题，增加请求完成后冷却防抖。
- 修复 AI 对话的多个问题：对话持久化失效、时间戳范围跳转、软键盘换行误发送、模板迁移、输入框体验等，并用自定义 InlineSyntax 重构时间戳解析以支持全格式。
- 修复直播心跳 30 秒间隔问题，改用正确的 appKey；改用平板端 UA 对齐全局。
- 修复屏蔽/白名单列表在 allowEdit: false 时无法删除项及手动输入添加失效的问题。
- 修复应用内小窗返回视频/直播页时未关闭不匹配小窗的问题。
- AI 视频分析功能默认值改为关闭，避免对无需求的用户造成干扰。
- （上游改动）修复播放器手势识别器在被竞技场拒绝时未正确取消的问题。（#2087）
- （上游改动）修复桌面端自定义 UI 缩放下 SafeArea 和窗口模式判断异常。（#2002）
- （上游改动）依赖升级。
- （社区贡献）多项细节优化，涉及 1080p 画质、导入导出、下载页、骨架屏、SponsorBlock seek 等。（#2032）

## 2.0.7.1 -[March7th] - 2026-05-07

### Added
- 弹幕屏蔽列表支持导入/导出，方便使用AI进行编辑和跨设备迁移或备份。（#100）
- 「我的」页卡片板块新增编辑功能，可自定义显示/隐藏各板块，并新增「稍后再看」卡片板块支持。
- 评论过滤新增"保留 UP 主觉得很赞的评论"和"保留 UP 主参与回复的评论"两项豁免选项，豁免优先级仅次于白名单；同步调整过滤执行顺序（等级→屏蔽用户→关键词→带货），并修正等级屏蔽的文案说明。
- UP 主备注现在支持显示在动态页和视频详情页的作者名称后。
- （上游改动）桌面端音频播放页支持调节音量。（#1950）

### Changed
- （上游改动）优化 Android 倾斜设备角度触发横竖屏切换的逻辑。（#1953）
- （上游改动）评论区转发到动态的文字按钮改为图标按钮。（#1937）
- （上游改动）直播间发送弹幕面板的半透明背景改为透明。（#1944）
- （上游改动）Opus 专栏图片支持点击查看大图。
- （上游改动）自定义图标更新，多处图标样式优化。

### Fixed
- 修复直播间小窗（悬浮窗）未受应用内画中画开关控制的问题。（#98）
- （上游改动）修复评论区布局问题。（#1925）
- （上游改动）修复 iOS 侧滑手势与底部弹出冲突的问题。（#1929）
- （上游改动）修复部分 Android 设备无法降低系统亮度的问题。
- （上游改动）修复关闭二级页面时其余手势被意外取消的问题。（#1947）
- （上游改动）升级 Flutter SDK 至 3.41.9。
- （社区贡献）修复视频横竖屏方向切换相关问题。（#1926）
- （社区贡献）修复搜索结果标题中 HTML 符号字符显示异常的问题。（#1956）

## 2.0.6.1-[Cyrene] - 2026-05-02

### Added
- UP 主空间页和关注列表新增自定义备注功能，支持在空间页三点菜单或备注区点击编辑，数据持久化本地存储，清空保存则删除备注。
- 过滤列表编辑体验增强：关键词列表支持就地点击编辑（失焦或回车保存），用户屏蔽列表改为可长按复制的可选文本，操作更直观。
- （上游改动）直播全屏模式下的 SuperChat 展示宽度支持自定义调节。（#1910）

### Changed
- （上游改动）SuperChat 结束时间计算逻辑优化，显示更准确。
- （上游改动）浮动列表头部（SliverFloatingHeader）行为修复与优化。（#1917）

### Fixed
- 修复 iOS 从小窗（PiP）返回全屏后播放器意外暂停的问题（surface 脱离为异步操作，将状态恢复延迟至下一帧执行，并正确保留小窗期间的播放意图）。
- 修复 Android 重启应用后应用内音量未恢复至上次设置值的问题。
- （上游改动）修复 Android 端手动调低亮度后亮度被异常重置的问题。
- （上游改动）更新 iOS BottomSheet 补丁，修复相关崩溃。（#1929）
- （社区贡献）修复播放器横竖屏方向切换相关问题。（#1935）

## 2.0.5.2-[Cifera] - 2026-04-30

### Changed
- （上游改动）**重新启用**图片预览时自动隐藏系统状态栏与导航栏（上个版本因稳定性回退，此次修复后重新上线）。
- （上游改动）收藏夹排序、关注分组排序、底栏按钮排序的拖拽交互逻辑统一优化，体验更流畅。
- （上游改动）直播间消息列表在需要时自动刷新，减少后台切回后弹幕断流的情况。
- （上游改动）折叠屏尺寸处理优化，展开/折叠状态下的界面适配更准确。
- （上游改动）直播 SuperChat 卡片、动态、收藏夹等多处 UI 细节微调。
- （上游改动）iOS 平台 BottomSheet 弹出行为修复。（#1906）

### Fixed
- 修复直播间弹幕列表自动滚动异常（滚动位置跳动），以及从后台切回后弹幕停止更新的问题。
- 修复多账号场景下跨视频跳转时错误恢复至上一条视频旧进度的问题。
- （上游改动）改善 Android 小窗与分屏模式下的窗口处理逻辑。（#1908）

## 2.0.5.1-[Castorice] - 2026-04-29

### Added
- 离线缓存视频新增 CC 字幕下载与离线播放支持，下载时自动抓取字幕文件，播放本地缓存时可正常显示字幕。（#84）
- 播放器新增应用内音量控制功能，支持在不调整系统音量的前提下独立控制应用音量。（#85）
- 评论区过滤功能增强：新增按用户 ID 屏蔽和按账号等级过滤，帮助更精准地屏蔽低质内容。（#82）
- （上游改动）关注分组新增自定义排序支持，可手动调整分组顺序。
- （上游改动）创建收藏夹或关注分组后自动将当前视频加入，减少重复操作。
- （上游改动）动态投票卡片支持查看投票配图。
- （上游改动）用户空间搜索切换为 gRPC 接口，数据更完整，支持更多视频信息展示。
- （社区贡献）评论列表新增"添加到关键词过滤"快捷入口，可直接从评论操作菜单将内容加入过滤列表。（#1903）

### Changed
- （上游改动）视频卡片新增视频尺寸预检，可提前识别竖版/横版视频并优化卡片布局，适用于历史、收藏、搜索等多处列表。
- （上游改动）动态/话题页的可拖动底部面板重构优化，拆分为独立组件，交互更流畅。
- （上游改动）文本选择交互优化，移除冗余的自定义 Flutter 实现，改用 SDK 原生支持，减少维护成本。
- （上游改动）音频响度归一化处理逻辑优化，提升不同视频间的音量一致性体验。
- （上游改动）横向视频卡片数据模型统一，减少冗余定义，提升一致性。
- （上游改动）图片浏览手势交互优化。
- （上游改动）视频页退出/返回处理逻辑优化。
- （上游改动）投稿面板改为实时获取视频时长，显示更准确。
- （上游改动）**撤回**上个版本"图片预览时自动隐藏系统栏"功能（该功能存在稳定性问题）。
- （社区贡献）定时关闭功能在退出前自动同步当前视频播放进度，避免关播记录丢失。（#1896）

### Fixed
- 修复应用内小窗（PiP）返回主界面时视频自动暂停的问题。
- 修复小窗模式返回后无法切换"仅音频"模式的问题。（#83）
- 修复离线缓存视频在开启弹幕合并时弹幕不显示的问题。（#91）
- 修复音量增强功能二次确认手势判断不准确的问题。
- 修复评论区关键词过滤在上游存储格式变更后失效的问题（新旧格式兼容）。
- 修复 Opus 专栏正文字体过小的问题（新格式用 font_level 字符串替代了数字 font_size，导致回退到默认字号）。（#1897）
- 修复使用 AAudio 输出时系统压低音量（如来电通知）触发应用内音量指示器误弹的问题。（#1899）
- （上游改动）修复收藏夹排序操作不生效的问题。
- （上游改动）修复图片手势识别异常的问题。
- （上游改动）修复播放器控制器相关问题。（#1904）
- （上游改动）修复 SVG 图片加载失败时错误展示逻辑不正确的问题。
- （上游改动）iOS 上禁用屏幕亮度自动重置行为，避免播放后亮度异常。

## 2.0.4.1-[SliverWolf] - 2026-04-20

### Added
- 直播超级聊天（SC）卡片新增发送时间显示，可以在播放器设置中设置（#81）
- 新增评论区点赞/点踩按钮位置交换选项，现在可在设置中调整布局顺序。（#79）
- （上游改动）评论区新增翻译按钮，当服务端返回 showTranslate 时显示，支持在线翻译评论内容。
- （上游改动）Linux 平台新增 Geetest 极验登录支持，通过 linux_webview_window 实现验证码界面。（#1889）

### Changed
- 点击底栏首页或动态 Tab 触发刷新时，新增固定位置的刷新指示器，不再随列表滚动位置变化而跳动。（#80）
- （上游改动）图片查看器全屏预览时自动隐藏系统状态栏与导航栏，提升沉浸感。
- （上游改动）播放器新增"移除安全边距"选项，允许视频画面延伸至系统栏区域。
- （上游改动）Android 横竖屏切换逻辑进一步优化，提升稳定性。
- （上游改动）滚动视图交互行为优化与修正。
- （上游改动）头像悬挂组件（pendant avatar）点击区域与渲染逻辑优化。
- （上游改动）设置页数据模型拆分重构（extra_settings / style_settings / model），SwitchItem 组件同步调整，便于后续维护扩展。
- （上游改动）直播间页面结构调整，将部分控制逻辑从 Controller 移入 View 层。

### Fixed
- （上游改动）修复 iOS 切换网络时 Dio 适配器未重置导致请求失败的问题。（#1885）
- （上游改动）修复桌面端 RichTextField 文本光标 affinity 判断错误的问题。
- （上游改动）修复弹幕 proto 字段编号不足导致扩展字段解析失败的问题。
- （上游改动）修复请求重试时账号管理器判断逻辑错误。
- （上游改动）修复竖向拖动手势识别器 isDyAllowed 初始值错误的问题。
- （上游改动）修复 iOS 构建问题。

## 2.0.3.1-[Nicole] - 2026-04-13

### Added
- 离线缓存播放新增元数据持久化，播放本地缓存时可完整恢复章节进度条与 SponsorBlock
- 弹幕合并设置新增"代表性时间点"百分位配置（默认20%），合并后弹幕时间戳的决定将基于更具代表性的时刻，而不再固定取最早一条，对话场景下效果更自然，不会出现提前出现的情况。
- 首页 App 端推荐视频卡片新增充电专属角标，方便快速识别充电视频。（#68）
- 倍速纳入单独视频设置，切换视频或复用播放器时自动重置为默认倍速，避免上一条视频的临时倍速影响下一条。
- 动态页关键词屏蔽新增快捷添加入口，可直接从视频菜单将相关词加入屏蔽列表。
- 检查更新新增"检测预发布版本更新"选项（默认关闭），开启后自动检查时将检测 pre-release 版本更新；"不再提醒"改为按版本号跳过，不再全局关闭自动检查，下个版本发布后仍会正常提示。
- （上游改动）新增 Bubble 页（大会员泡泡页），支持展示泡泡动态、分类浏览及相关 URL Scheme 跳转，并在历史记录、个人页等多处补充入口。
- （上游改动）Android 新增桌面快捷方式，支持从桌面长按应用图标快速跳转到下载或搜索。

### Changed
- 章节分割点在进度条上的视觉效果进一步优化，底部控制栏按钮顺序同步微调，视觉层次更清晰。
- （上游改动）进度条拖动交互行为优化。（#1887）
- （上游改动）视频页状态栏显示逻辑优化。
- （上游改动）重构 Android 屏幕方向处理逻辑，横竖屏切换更稳定，这个有反馈说效果不好，更新后麻烦多试几次看看还有没有问题，有问题我之前有写一套基于原本2.0.2版本基础优化的方案可以回退。

### Fixed
- 修复 PopupMenuButton 在预测性返回手势激活期间偶发崩溃的问题。
- 修复多账号配置下番剧缓存误报"需要大会员"的问题。
- 修复多账号配置下"回到上次观看位置"在番剧上失效的问题。（关闭 #66）
- 修复跨视频复用播放器时未重置临时播放器设置（倍速、画面比例等）的问题，避免上一条视频的临时设置意外延续到下一条。
- 调整缓存详情界面画质标注文本为（"目标画质"）。
- （上游改动）修复部分场景下返回按钮失效的问题。（#1883）

## 2.0.2.2-Linnea - 2026-04-08

### Added
- 离线缓存新增“全部视频 / 文件夹”双视图，支持本地文件夹管理、多对多归类、批量添加到文件夹，以及按当前文件夹顺序播放与连播，解决缓存内容越来越多后难以整理和查找的问题。
- 离线缓存支持手动排序，并补齐文件夹排序能力，让用户可以按照自己的观看习惯组织缓存内容，而不再只能依赖默认顺序。
- 下载合集内容时会自动创建并复用对应文件夹，避免同一合集的缓存视频散落在总列表里，降低后续整理成本。
- 动态流与推荐流新增共享白名单，并支持在视频菜单和作者面板中一键加白，减少用户反复屏蔽或放行同一位 UP 主的操作成本。
- Android 新增预测性返回支持（须设置过渡动画为Native），并提供开关项，让系统返回预览动画与应用页面切换更加一致。
- “我的”页面新增类似收藏区的历史记录卡片预览，方便用户快速继续最近看过的内容。
- 搜索结果列表新增“已点击视频标题变灰”效果，帮助用户快速区分已看与未看的搜索结果。
- Android 更新体验优化，支持自动识别设备架构并匹配更合适的 APK 下载入口，更新不再需要手动选择下载。
- （上游改动）用户主页新增更多空间页能力，包括预约按钮、舰长信息展示、舰长榜入口，以及 Android 用户快捷方式支持，方便高频访问常看的 UP 主。

### Changed
- 离线缓存卡片的删除、更新弹幕、添加到文件夹等操作统一移入右下角菜单，让长按专门用于进入多选，交互方式与收藏、稍后再看更一致。
- 快速收藏相关提示文案进行了调整，更加直观。
- 视频菜单、动态作者面板以及“允许与其他应用同时播放”等部分文案与操作顺序进行了微调，减少误解并提升可发现性。
- 章节进度条显示方式进一步优化，支持更直观地展示当前章节名称与章节分割点，降低用户在长视频中定位章节的成本。
- 升级了 GetX 相关实现，替换为自己的Fork版本，为预测性返回、提供底层支持。

### Fixed
- 修复离线缓存播放从小窗展开时出现灰屏、无响应，提升 PiP 与缓存播放之间的切换稳定性。
- 修复“从小窗展开后进入听视频再返回”时播放器消失的问题，避免播放器状态恢复不完整导致页面空白。
- 修复多账号配置下无法正确恢复上次观看进度的问题，避免用户被错误定位到开头或无法继续上次播放位置。
- 修复 API 签名中空格编码不一致导致的搜索 `API key error`，提高搜索请求的兼容性与稳定性。
- 修复预测性返回相关的界面闪烁与视频页顶部白线问题，让返回动画与页面渲染更加平滑。
