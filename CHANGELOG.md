**请谨慎更新，当前版本为预发布版本，可能包含未完成的功能或兼容性问题**

# [2.6.0-next.1](https://github.com/wenxig/pilinarafuture/compare/2.5.0...2.6.0-next.1) (2027-01-02)

### Features

* **accounts:** 投币确认按发起账号和资源复核余额额度并隔离迟到回执 ([ec0ed97](https://github.com/wenxig/pilinarafuture/commit/ec0ed9715766832c1e19631c369bb0b6454dfae4))
* **audio:** 合并跨页切歌并在暂停或改选后撤销自动跳转 ([5331f9f](https://github.com/wenxig/pilinarafuture/commit/5331f9f0cc3c07529ee24c5f336c5a6d53b3e6a2))
* **audio:** 按条目身份管理播放队列并隔离排序和双向分页 ([598f24c](https://github.com/wenxig/pilinarafuture/commit/598f24c2d48b01aac608b0478388b02021317374))
* **audio:** 隔离并发选曲并在打开失败时恢复原音轨和进度 ([68eea94](https://github.com/wenxig/pilinarafuture/commit/68eea94af9e5815803babd36c9e84e7c366b8181))
* **danmaku:** 归档批量导出只选择一次目标并保护已有文件 ([a19c209](https://github.com/wenxig/pilinarafuture/commit/a19c20968454c40c5ac3326df9b8f0d5ca0dec22))
* **danmaku:** 拖动进度时沿原轨迹重建弹幕并恢复跨段在屏内容 ([b574eda](https://github.com/wenxig/pilinarafuture/commit/b574eda084f1d3b10899ba4782a04fbbed7a0db5))
* **danmaku:** 让普通与全弹幕共享投票评分时间轴和可中断退场动效 ([57c7e6c](https://github.com/wenxig/pilinarafuture/commit/57c7e6cd32c1b3b1b480aab24ea1b459e4e78d00))
* **design:** 以类型化结果承接长菜单与大字体滚动 ([8d08f33](https://github.com/wenxig/pilinarafuture/commit/8d08f3340f0fc97230d8d4a143a6edaf9597037c))
* **design:** 按需创建按压动画并协调内外控件手势与键盘焦点 ([0069c36](https://github.com/wenxig/pilinarafuture/commit/0069c36553c73cdaa37dc6ef25fa12e14fe89331))
* **diagnostics:** 在本地按结果追踪关联步骤和会话资源的起止变化 ([e64f022](https://github.com/wenxig/pilinarafuture/commit/e64f0227dbcee0ecc455b27514243347370debbb))
* **domain:** 按内容和账号隔离异步读取与重复操作 ([3c1681c](https://github.com/wenxig/pilinarafuture/commit/3c1681cabbbdff106155bffe42e51bea71166614))
* **feed:** 推荐与热门网格平滑补位并从当前位置响应连续编辑 ([98b1f73](https://github.com/wenxig/pilinarafuture/commit/98b1f732a156bf895f8ed342ce89609def04d05b))
* **http:** 按会话合并并调度可独立取消的分集查询 ([595e68b](https://github.com/wenxig/pilinarafuture/commit/595e68badaaf90e417b5c98e2289bcef2bc2a3ae))
* **inference:** 用 Rust 实现独立的本地评论、昵称和头像推理引擎 ([6200b5a](https://github.com/wenxig/pilinarafuture/commit/6200b5aa686346a2986e29bf349cc48a6511e4e0))
* **models:** 分项管理评论模型并在校验和试运行后原子切换 ([f8fbf69](https://github.com/wenxig/pilinarafuture/commit/f8fbf69ba66dfd25f56b86fc027d444d4007d799))
* **models:** 支持暂停与跨重启续传并保护已启用的模型 ([7a812dc](https://github.com/wenxig/pilinarafuture/commit/7a812dc802bbd13e2e44a251eaa16fc256523f4a))
* **motion:** 侧滑面板按速度和距离响应并支持取消与回弹接管 ([04ed280](https://github.com/wenxig/pilinarafuture/commit/04ed28089765148ebcfca7782941caeafc6feff5))
* **motion:** 统一对话框来源动效和底部面板的系统减弱策略 ([6e48869](https://github.com/wenxig/pilinarafuture/commit/6e48869ce4f0b7f0a573e4f2948b441794711b3c))
* **motion:** 统一标签页与指示器切换并随系统动态调整 ([78f949f](https://github.com/wenxig/pilinarafuture/commit/78f949fa5a90e9aec13110d48aca50e3e3af06fe))
* **motion:** 计数按增减方向切换并合并连续更新和撤销反馈 ([f46ef34](https://github.com/wenxig/pilinarafuture/commit/f46ef34f118ab4c438fa6c46b80aae10b51f21d7))
* **motion:** 让列表回顶、片尾、字幕和主题跟随系统减弱动态效果 ([453c47e](https://github.com/wenxig/pilinarafuture/commit/453c47e6f662a4b0e1c591c0f8598ef343e7ea4c))
* **performance:** 关联分页、播放地址、传输尝试和重试结果 ([579a00e](https://github.com/wenxig/pilinarafuture/commit/579a00e0ffe73077c02aba5c8f3f0b65e07c56bf))
* **performance:** 关联启动、根标签及可中断页面切换的帧归属 ([b61933b](https://github.com/wenxig/pilinarafuture/commit/b61933be75339a63a27a7e1958409a1a4f736a19))
* **performance:** 分离平台指令、首画面、缓冲与弹幕及评论处理耗时 ([ff54f3b](https://github.com/wenxig/pilinarafuture/commit/ff54f3b5bc36475cc9310687f1236c88a1ef4d9d))
* **performance:** 分离界面与光栅超时并隔离滚动基准的网络干扰 ([9105fda](https://github.com/wenxig/pilinarafuture/commit/9105fdaf4c496be9c56573618b2c60e3efd9744e))
* **performance:** 对照三档刷新预算并记录连续帧间隔 ([6990142](https://github.com/wenxig/pilinarafuture/commit/69901421805ed7adb562fb103bde2c872eff46b8))
* **performance:** 按需采集分场景帧耗时和异步操作链路 ([a6d77aa](https://github.com/wenxig/pilinarafuture/commit/a6d77aae9c3c4dfa06d0459667cbd1d2f559ab97))
* **performance:** 校验并汇总各档刷新预算与连续帧间隔 ([39a4241](https://github.com/wenxig/pilinarafuture/commit/39a424124bb1f13bcc616e6626e2cc28b9355540))
* **performance:** 记录自定义字体装载结果并归档等待时间对照 ([0418b1f](https://github.com/wenxig/pilinarafuture/commit/0418b1f8dbaa0f8a2f4f9aee9cc417ece8dc8772))
* **performance:** 采样资源占用并按刷新率分级慢帧 ([83d93a5](https://github.com/wenxig/pilinarafuture/commit/83d93a558c446b6f5df25b00a14de58f2b556188))
* **perf:** 统计评论头像与弹幕缓存命中和在途复用 ([96cdea3](https://github.com/wenxig/pilinarafuture/commit/96cdea3dde609616ca961ebb84a00327f3dac23c))
* **playback:** 按播放会话处理定时暂停和听书换篇交接 ([7210263](https://github.com/wenxig/pilinarafuture/commit/7210263d20cea7993c25557f86c36e0d23581c56))
* **playback:** 让重连服从暂停与切集并记录排队和恢复耗时 ([3b30f59](https://github.com/wenxig/pilinarafuture/commit/3b30f59aa94f406afd79db8f7e423054cb351f04))
* **player:** 为全屏控件增加可选自由摆放、吸附引导线和单项归位 ([7819988](https://github.com/wenxig/pilinarafuture/commit/78199886fa588d378536582f3a5dfd30b1731291))
* **player:** 按可用画面吸附中线和控件边缘并在旋转时避让重叠 ([981b1e8](https://github.com/wenxig/pilinarafuture/commit/981b1e8f8e9e8b0a86f28050d43c1ffcf1b89b93))
* **player:** 支持转屏中反向切换并跟踪平台请求耗时 ([63e3187](https://github.com/wenxig/pilinarafuture/commit/63e3187263df97387e948701351d68f14c747268))
* **player:** 默认自动跳转到上次观看的分 P 并续播 ([eb94060](https://github.com/wenxig/pilinarafuture/commit/eb940602c9eb79eef06e3dd879842110f85c228d)), closes [#4](https://github.com/wenxig/pilinarafuture/issues/4)
* **replies:** 支持取消头像模型安装并将文件校验移出界面线程 ([8fd20f2](https://github.com/wenxig/pilinarafuture/commit/8fd20f21eb28ea5a33a006f3f89578452ccb99aa))
* **replies:** 改用独立本机推理并在启动与设置中按需下载更新模型 ([3ac17a5](https://github.com/wenxig/pilinarafuture/commit/3ac17a59abab3aeb1cb408b24fc14ba252562407))
* **reviews:** 追踪模型安装与文件复用并加入 Rust 流式校验基准 ([2c31bcf](https://github.com/wenxig/pilinarafuture/commit/2c31bcfc0caaf83786e9bfef47411f5ae6c7bd65))
* **runtime:** 用父页面管理已挂载标签并按连接顺序逆向解除监听 ([35ae7cb](https://github.com/wenxig/pilinarafuture/commit/35ae7cb999938a98b1059085f8c6578e9a9dcaaa))
* **runtime:** 用独立释放句柄管理跨页面共享会话 ([a344c63](https://github.com/wenxig/pilinarafuture/commit/a344c631aac71f49cd8301ccfc641065e35d4998))
* **runtime:** 用组件树提供强类型功能会话并隔离同类页面实例 ([f179fb9](https://github.com/wenxig/pilinarafuture/commit/f179fb9d51e2bdc7000cae4e6edaec9a4f0b0916))
* **runtime:** 让页面独占视图模型并按依赖逆序释放 ([38d2605](https://github.com/wenxig/pilinarafuture/commit/38d260535e9c315b11987bd4536c5909c36301ab))
* **search:** 复用延迟构建的折叠动效并让失效建议立即停止响应 ([2af8048](https://github.com/wenxig/pilinarafuture/commit/2af80486df908e89cd33b4b8e2451d2ea71c4a4c))
* **settings:** 共用慢帧和资源摘要并支持中英文文字报告 ([01f74ea](https://github.com/wenxig/pilinarafuture/commit/01f74ea291abc9f424168f257e456ac434af6021))
* **settings:** 提供本机性能录制、分场景查看和脱敏导出 ([918f1e0](https://github.com/wenxig/pilinarafuture/commit/918f1e0691fa01ce4b0922f60f34ae9a0616cf30))
* **state:** 明确状态订阅的首值、清理和集合变更契约 ([62b3895](https://github.com/wenxig/pilinarafuture/commit/62b3895760b5a70811accf130d0adce6c71c8d6e))
* **subtitles:** 支持浏览器内存导入和定时对白跨格式转换 ([0e67afb](https://github.com/wenxig/pilinarafuture/commit/0e67afba2db1ae69a11aee15886781b92ad63f91))
* **ui:** 为头像卡片和播放器操作接入可中断按压与键盘激活 ([b31fb76](https://github.com/wenxig/pilinarafuture/commit/b31fb76269e00874658d3804aa00e0460fbb3b0b))
* **ui:** 评论搜索直播等独立内容区按查询阶段切换并保留原有交互 ([50b809e](https://github.com/wenxig/pilinarafuture/commit/50b809ea7c694772280f11a7b570d792b47dfe4a))
* **video:** 仅在番剧选集信息完整且仍为当前请求时切换剧集 ([42c284f](https://github.com/wenxig/pilinarafuture/commit/42c284f69cfb94c170647343d003e3eee28064e7))
* **video:** 按内容身份维护双向媒体队列并完整混排新增页 ([931ad6c](https://github.com/wenxig/pilinarafuture/commit/931ad6c52300923badfdc661cd62503cf6228793))
* **video:** 按确认字段归并互动结果并将扣币回执绑定原始钱包 ([1440dca](https://github.com/wenxig/pilinarafuture/commit/1440dca914ee6b8c8bc15b1e3e170f31eb771535))
* **video:** 独立维护分集播放顺序并按新目录重定位当前分区和分集 ([3e591f6](https://github.com/wenxig/pilinarafuture/commit/3e591f696fdc9440db49727acae4d28047ae8e7b))
* **video:** 统一前后集选择与列表循环边界并避免展开整个合集 ([48a7346](https://github.com/wenxig/pilinarafuture/commit/48a7346566ed86149b7f937d1264bba0e77efd68))

### Bug Fixes

* **accounts:** 隔离账号持久化并阻止迟到响应覆盖新登录 ([e047c1d](https://github.com/wenxig/pilinarafuture/commit/e047c1dd6f413c93db5be1ba0f01b11df3203273))
* **accounts:** 隔离跨站请求并保持重试期间的账号一致 ([d714870](https://github.com/wenxig/pilinarafuture/commit/d71487059981a9d14a2206f292487ee7eb1b2b4e))
* **account:** 将匿名凭据请求移出账号构造和评论渲染 ([e2a52a2](https://github.com/wenxig/pilinarafuture/commit/e2a52a20b9bebe4796cbafdba8bedf7824377269))
* **account:** 按登录实例隔离余额并拒绝投币前的过期快照 ([843b24e](https://github.com/wenxig/pilinarafuture/commit/843b24e5c1a7c78f87d8626f235544a5278509a8))
* **android:** 虚拟设备默认使用软件解码并保留用户手动选择 ([4b8136e](https://github.com/wenxig/pilinarafuture/commit/4b8136eea2fcd3ff82c947729abfad0be70e5108))
* **async:** 解决账号初始化和自定义字体装载等待自身的问题 ([04d3e95](https://github.com/wenxig/pilinarafuture/commit/04d3e95e52278243dd95f14a546d30ec51c3014b))
* **danmaku:** 先完整校验屏蔽规则再分步同步并确认删除范围 ([5f970d1](https://github.com/wenxig/pilinarafuture/commit/5f970d159d05eab967c164dd004c73a5b7247dc8))
* **danmaku:** 分离本机弹幕屏蔽和账号黑名单并支持独立解除 ([3a0871c](https://github.com/wenxig/pilinarafuture/commit/3a0871c498001abe3856af8538779ec1ca796642))
* **danmaku:** 发送时锁定播放源和文本快照并保留后续输入 ([c465dff](https://github.com/wenxig/pilinarafuture/commit/c465dffccd3775a8004cd73de4df86f9cdadf2d4))
* **danmaku:** 将发送回执纳入当前会话的轨迹并去重后续分段 ([b3757cf](https://github.com/wenxig/pilinarafuture/commit/b3757cffd9be93763a4f3785e167720f0967dbd6))
* **danmaku:** 连续拖动只排队当前分段并允许失败预取在播放时重试 ([56104f7](https://github.com/wenxig/pilinarafuture/commit/56104f7b0ae50ff9c57621c926c58fa55802f2a3))
* **danmaku:** 连续播放补齐跳过的时间片并在主动跳转时清空游标 ([ac97d72](https://github.com/wenxig/pilinarafuture/commit/ac97d728cfbd391c7963442d6be33b805e9a139c))
* **desktop:** 最小化与收起到托盘共用暂停逻辑并校验恢复权限 ([d9a8ce7](https://github.com/wenxig/pilinarafuture/commit/d9a8ce70442a43fcdafa89c732ba1a0c3356a4df))
* **download:** 校验续传范围并在整段重下完成后再替换文件 ([38fe8c5](https://github.com/wenxig/pilinarafuture/commit/38fe8c5987cd2e749af7c0c69906c2d531da761d))
* **dynamics:** 转发编辑器随展开获得焦点并移除延时回调和自绘布局 ([e8d4042](https://github.com/wenxig/pilinarafuture/commit/e8d40424f4006568a4aac2cf1f526ac4f1712a39))
* **export:** 一次写入完整图片并保留上次成功生成的桌面备份 ([cf38ac0](https://github.com/wenxig/pilinarafuture/commit/cf38ac0be1398554635b40dd9ad559474abcc10a))
* **export:** 区分浏览器下载请求和已确认的本地保存 ([61bf077](https://github.com/wenxig/pilinarafuture/commit/61bf077cfffd3635738e27b269315e29bf65c751))
* **feed:** 按推荐实例移除卡片并统一刷新标记两侧的分页行为 ([882694f](https://github.com/wenxig/pilinarafuture/commit/882694f84cf3e968efead8f9e7af61c3651281b0))
* **http:** 防止已读回执和推荐反馈被当作普通读取重放 ([2efbf80](https://github.com/wenxig/pilinarafuture/commit/2efbf8032f8765f2694614f0b8ad5d38974ba8cb))
* **http:** 限制请求重放范围并在取消时立即终止退避 ([3ac8d6e](https://github.com/wenxig/pilinarafuture/commit/3ac8d6e9e2c74bbc4bceb32bd2ef4120b5cd24c0))
* **live:** 在启动和恢复前绑定播放权并隔离清晰度请求 ([5fea89a](https://github.com/wenxig/pilinarafuture/commit/5fea89afb606056a5f73aebd14a5b43847bdd72b))
* **live:** 按房间和账号隔离弹幕草稿并保留大表情发送时的文字 ([c0e3274](https://github.com/wenxig/pilinarafuture/commit/c0e32745719df991c7b7eee8d16b8aa0c0edeffa))
* **match:** 沿用赛事评论来源打开楼中楼分享 ([bd30a7d](https://github.com/wenxig/pilinarafuture/commit/bd30a7dc5c26a28c8d66a5a025b7f3281d42b569))
* **models:** 显示待下载模型并让启动提示定时收起 ([b980e4d](https://github.com/wenxig/pilinarafuture/commit/b980e4d03d290379502e157c2aa019c84f3441f0))
* **motion:** 控件卸载时解除按压指针并忽略剩余拖动事件 ([70a1919](https://github.com/wenxig/pilinarafuture/commit/70a19195b84eed4b4d777d5f43f4f9bb8c090729))
* **motion:** 统一尺寸过渡并在动态切换系统偏好时保留子树状态 ([fede852](https://github.com/wenxig/pilinarafuture/commit/fede85265736959cd275fc6401c45ef76dcb5cc8))
* **motion:** 长标题只在可见且溢出时滚动并支持手动浏览 ([9b50a26](https://github.com/wenxig/pilinarafuture/commit/9b50a2622d406670669ee355050638b4cb39a4aa))
* **navigation:** 阻止退出中的局部面板关闭后继面板或宿主页 ([6f605f6](https://github.com/wenxig/pilinarafuture/commit/6f605f6368b1dbfbce8d4f847bbbf8b1f1354b89))
* **performance:** 容忍桌面窗口尚未绑定显示器的预热帧 ([d890eb3](https://github.com/wenxig/pilinarafuture/commit/d890eb30d20f224da912502ee8ccfe75a27c186a))
* **playback:** 串行打开最新媒体并隔离过期播放暂停和倍速回调 ([38201c0](https://github.com/wenxig/pilinarafuture/commit/38201c0a9f9d919040ea8d72b20b3bdda21065db))
* **playback:** 定时送达暂存分片并用同一时钟验证合并、跳转和取消 ([c244002](https://github.com/wenxig/pilinarafuture/commit/c244002b4fcc76d80c35430fad1ba1d2ddaf4bab))
* **playback:** 按播放权与账号版本隔离视频请求和解码回调 ([8c79e66](https://github.com/wenxig/pilinarafuture/commit/8c79e66dd5d5193e43ce87085d4c8eba27f865dd))
* **playback:** 让播放事件支持回调中解绑和嵌套派发并先记录原片进度 ([cc186de](https://github.com/wenxig/pilinarafuture/commit/cc186de1918a450ee826e680fda979c22ebda296))
* **playback:** 阻止过期播放指令或朗读任务抢回音频焦点 ([9ef297c](https://github.com/wenxig/pilinarafuture/commit/9ef297c8e67e6a926678284f2a7cf9029ee6fb49))
* **player:** 共用互动回执并避免切歌和切账号后错改统计 ([b8a9504](https://github.com/wenxig/pilinarafuture/commit/b8a950450cfc73b68d47c6432da0cd3381f0aca0))
* **player:** 小屏和大字号保留全屏编辑操作区并让参考线避开控件 ([094a590](https://github.com/wenxig/pilinarafuture/commit/094a590328be881ff87aa8989b66593d363b2226))
* **player:** 持有原播放引用并隔离过期跳转的画中画回调 ([c65101b](https://github.com/wenxig/pilinarafuture/commit/c65101b13f54f474eb3bd8a4ac5f09c43b69c6f9))
* **player:** 用媒体时序处理续播与换源拖动并共享网速采样 ([691cf76](https://github.com/wenxig/pilinarafuture/commit/691cf764270d632f56b5f47a2653be48aae7b25d))
* **player:** 由桌面窗口接管小窗尺寸与置顶恢复并隔离过期释放 ([fac08d6](https://github.com/wenxig/pilinarafuture/commit/fac08d6b8549c850e75c508ad081d51a6de4f867))
* **player:** 统一辅助视频的解码设置并串行管理实况照片和动态封面 ([3661b48](https://github.com/wenxig/pilinarafuture/commit/3661b4809b75389e1c6993f142798ddf533803d4))
* **player:** 避免播放器尚未就绪或释放后读取空状态 ([31227d8](https://github.com/wenxig/pilinarafuture/commit/31227d82d60aba967632b737d6c7efd7ebb6c560)), closes [#5](https://github.com/wenxig/pilinarafuture/issues/5)
* **publish:** 让上传失败可重试并随编辑器取消图片批次 ([79a8d19](https://github.com/wenxig/pilinarafuture/commit/79a8d1950fc3a9ac58e5d8533ebc48523df3f7d0))
* **release:** 按功能、修复、性能优化和重构排序发布说明 ([b601a89](https://github.com/wenxig/pilinarafuture/commit/b601a89fdcf98314c02871a2bbb6555c0460bbf5))
* **release:** 移除误拼的 pref 提交类型兼容逻辑 ([a13e40f](https://github.com/wenxig/pilinarafuture/commit/a13e40f9bb8fc2d8c94dbcdd88f644df47649933))
* **replies:** 主账号变更失效旧审核并在关闭存储前释放模型与反馈 ([c7f8dab](https://github.com/wenxig/pilinarafuture/commit/c7f8dab9aa262dc21013b9588d71377f574beb39))
* **replies:** 以实际面板生命周期防止楼中楼重复打开并隔离不同列表 ([7bf2d80](https://github.com/wenxig/pilinarafuture/commit/7bf2d809b15f5fb1e526e17ff7103a02ba9653a1))
* **replies:** 按主题与评论身份同步删除及折叠树计数 ([a4b43c2](https://github.com/wenxig/pilinarafuture/commit/a4b43c2a70f227674ad5f5998a65f5c252b9b430))
* **replies:** 提交推理时固定所需的模型路径并隔离排队中的配置变更 ([46001ed](https://github.com/wenxig/pilinarafuture/commit/46001edef5c252173555db30d97d53960737709c))
* **replies:** 支持从固定提交续取头像分类器并准确显示剩余大小 ([f8206e2](https://github.com/wenxig/pilinarafuture/commit/f8206e28a970ab313421bc6cbfd4f068c0296747))
* **replies:** 模型遇到限流时保留进度并按服务器时间提示重试 ([ce64766](https://github.com/wenxig/pilinarafuture/commit/ce647663b89a5025412e6813b3cf5d800d8a82a5))
* **replies:** 统一楼中楼分页并让评论树在请求失效或失败时停止 ([876b038](https://github.com/wenxig/pilinarafuture/commit/876b038b94db2610e6c38ca86a668fc24c348b15))
* **replies:** 置顶时按当前主题定位并拒绝并发和过期操作 ([b8f7dc8](https://github.com/wenxig/pilinarafuture/commit/b8f7dc8d2976247d819a5444f7173cc37b07060c))
* **replies:** 评论分页错误保留已读内容并提供原位重试 ([53f91d2](https://github.com/wenxig/pilinarafuture/commit/53f91d264cb6fe1596a77c963e02f3fad2bc1e0e))
* **replies:** 隔离评论分页与传输并拦截失效会话和游标循环 ([a2dc7b1](https://github.com/wenxig/pilinarafuture/commit/a2dc7b1686d8f96b411f8eec20cb68c089afaa90))
* **reply:** 仅对 AI 自动检测应用时间基线并补全带货链接识别 ([e22e636](https://github.com/wenxig/pilinarafuture/commit/e22e63647b1276ab0184d15e61835722dc982627)), closes [#5](https://github.com/wenxig/pilinarafuture/issues/5)
* **report:** 防止重复提交和跨账号处理并修复英文网页入口 ([bc71db5](https://github.com/wenxig/pilinarafuture/commit/bc71db53e3404ba96367920d6d2bbc5fbcaccf62))
* **router:** 让列表从所在路由恢复位置并兼容独立页面 ([7ac5b69](https://github.com/wenxig/pilinarafuture/commit/7ac5b694611cc6ac3f602aac5727992ecec38258))
* **router:** 跳过没有所属页面的播放器地址回写 ([f81ba03](https://github.com/wenxig/pilinarafuture/commit/f81ba03fc3ff019837e57da7215772544fb6e8a0))
* **segments:** 隔离跨分P回包并仅添加新片段的进度刻度 ([b968e56](https://github.com/wenxig/pilinarafuture/commit/b968e5683bef7c43bfdac6f5eff6d4f836eb18a1))
* **space:** 按请求完成信号补载过滤结果并为暂停和重试提供入口 ([c4d61c1](https://github.com/wenxig/pilinarafuture/commit/c4d61c10094bd6495edd721eb2bc635e627db6d4))
* **video:** 保留媒体地址加载中的播放操作并复用页面监听绑定 ([5c03c7b](https://github.com/wenxig/pilinarafuture/commit/5c03c7b32796ecc4d9c8d380725225a0b9359d0b))
* **video:** 切换媒体列表顺序和跨页删除时保护当前播放与剩余条目 ([7706c26](https://github.com/wenxig/pilinarafuture/commit/7706c26e1aefa112e798416e707177d2bdd6b5d5))
* **video:** 按内容和账号隔离在线人数、标签、稍后再看与总结回调 ([10a67ba](https://github.com/wenxig/pilinarafuture/commit/10a67ba6dc3738ffd20edf4462e27f3e407697e8))
* **video:** 让播放列表在窄屏和大字体下保留视频统计与删除操作 ([c5f8f09](https://github.com/wenxig/pilinarafuture/commit/c5f8f09c9ea47c253af02b1c1accfdcf57eb9899))
* **video:** 让选集按实际分区和布局定位并移除切换时的固定等待 ([4c65232](https://github.com/wenxig/pilinarafuture/commit/4c652328cbce07536a936d18c3d32d1ad38a3868))
* **video:** 跨页选集复用预取请求并在失效或游标停滞时终止 ([adaf1c7](https://github.com/wenxig/pilinarafuture/commit/adaf1c79849d99179ed007940662ff9872892bea))
* **web:** 切换媒体时同步清理状态并支持字幕跟手拖动与撤销 ([c1d0bdb](https://github.com/wenxig/pilinarafuture/commit/c1d0bdb27f022c96c2a6aacb9ebe9e465da02335))

### Performance Improvements

* **android:** 首次打开内置网页时再配置浏览器代理与启动登录状态 ([7e1b776](https://github.com/wenxig/pilinarafuture/commit/7e1b776c2836975aeaa0d7c63d4a3cc8f483fa14))
* **app:** 并行恢复应用存储和语言资源并测量导航就绪时间 ([ea5848b](https://github.com/wenxig/pilinarafuture/commit/ea5848b213aad863cd592e6ac92f977f48327f13))
* **chat:** 按内容实际增高跟随回答与思考并让手势接管滚动 ([dbb4afa](https://github.com/wenxig/pilinarafuture/commit/dbb4afa313eca8287a78a095640ef2e90bc2aff4))
* **chat:** 按回答更新流式正文并将思考计时限制在可见标签 ([d5e4ce6](https://github.com/wenxig/pilinarafuture/commit/d5e4ce623333f38b1f7d542e029981f34375ed5b))
* **danmaku:** 保持原始清晰度并用图集行尾空位分摊重复文字上传 ([cf838fa](https://github.com/wenxig/pilinarafuture/commit/cf838faae0261a95c443a40799fa4e86accceef3))
* **danmaku:** 先批量移除专包关联并在后台事务删除归档 ([fdc1da5](https://github.com/wenxig/pilinarafuture/commit/fdc1da5e192a36c6dc63ebfd4cf93226e255e665))
* **danmaku:** 分帧回收过期图集并防止共用文字占住旧页 ([5c6c200](https://github.com/wenxig/pilinarafuture/commit/5c6c2004327b6664344829e398669174f254e6a8))
* **danmaku:** 分帧释放图集的临时段落并减少布局状态写入 ([b312a05](https://github.com/wenxig/pilinarafuture/commit/b312a05e1bbea9881cffa89b55f0e02f905a2e8e))
* **danmaku:** 分帧预排整组弹幕并分别记录字形和纹理耗时 ([afd6a77](https://github.com/wenxig/pilinarafuture/commit/afd6a779418387958b47208387c2d034b0dce05c))
* **danmaku:** 分帧预热即将入屏的纹理并单列预热阶段 ([f634449](https://github.com/wenxig/pilinarafuture/commit/f634449eb1cc30eb715602513781f1f0dff2f503))
* **danmaku:** 只复制本人标记发生变化的弹幕并对照验证原始消息 ([1ab4b80](https://github.com/wenxig/pilinarafuture/commit/1ab4b80f43bf3d8665168ce7d4bc1a817c874ccb))
* **danmaku:** 合并文本排版并在纹理预算内逐行对齐物理像素 ([295e5e7](https://github.com/wenxig/pilinarafuture/commit/295e5e76155c4fd709a054629860e07a60fd65cb))
* **danmaku:** 回拖未越过弹幕起止点时复用绘制指令 ([f2ed201](https://github.com/wenxig/pilinarafuture/commit/f2ed2016cb0ca4424a4242a18593fa5df73e1885))
* **danmaku:** 在空屏时加快预排并避开首帧索引峰值 ([a1d3717](https://github.com/wenxig/pilinarafuture/commit/a1d37170c03bc08b2dea10649f2637ab8c1c7be5))
* **danmaku:** 复用分组排版并保留时钟校准时仍有效的预热结果 ([a8cde84](https://github.com/wenxig/pilinarafuture/commit/a8cde841267d1349ce1f39c651e09d95293929ef))
* **danmaku:** 复用图集排版索引并按刷新率控制预热工作量 ([bf3bbee](https://github.com/wenxig/pilinarafuture/commit/bf3bbee12062e57794bd5713c472e95e1820d656))
* **danmaku:** 惰性分批读取点赞状态并合并跳转后的查询 ([02b69b1](https://github.com/wenxig/pilinarafuture/commit/02b69b11d35dec2692bea0cea070d83695f81bef))
* **danmaku:** 拆分时间轴与图集并按入场和到期复用绘制缓冲 ([b293076](https://github.com/wenxig/pilinarafuture/commit/b29307608450bd64ea5fd751529fbce5b5111651))
* **danmaku:** 按倍速提前准备密集弹幕并为下一批回收离屏图集 ([82782fd](https://github.com/wenxig/pilinarafuture/commit/82782fd3ccb437c7be67b9018710ae44e0d1d47e))
* **danmaku:** 提供异步归档读写并测量事件等待和完整耗时 ([a2f8b1b](https://github.com/wenxig/pilinarafuture/commit/a2f8b1bf4a8036746eac7dc270f4eab05f54d367))
* **danmaku:** 让图集布局按帧让出时间并复用同一套即时排版 ([c945706](https://github.com/wenxig/pilinarafuture/commit/c9457062be36a786a589e54ef750aa07f09a639b))
* **danmaku:** 让重复文字就近合批并按单条宽度分配纹理 ([1ae9d7d](https://github.com/wenxig/pilinarafuture/commit/1ae9d7deb5277ae06c5cad574c99937aa83f1d79))
* **danmaku:** 预排按预算扩展纹理页并复用已到期的分批绘制方案 ([14bde23](https://github.com/wenxig/pilinarafuture/commit/14bde236070899b7e32574cf79a5bd9d135a78f9))
* **discovery:** 合并视频卡片统计与封面绘制并按需驱动补位动效 ([1825812](https://github.com/wenxig/pilinarafuture/commit/1825812518c483f967edc8b6cca02d04cba14b25))
* **downloads:** 按条目响应离线播放进度并移除返回后的定时强制刷新 ([e632403](https://github.com/wenxig/pilinarafuture/commit/e632403e5f95ebea56ed717b36ee6301b532c2f1))
* **home:** 复用网格尺寸并让定宽操作按钮共享命中范围与样式 ([3778ae5](https://github.com/wenxig/pilinarafuture/commit/3778ae5022174d836b5eb9eeafed392f7980bb09))
* **home:** 让卡片和菜单共享墨水表面并省去透明角标描边 ([136e3b1](https://github.com/wenxig/pilinarafuture/commit/136e3b15e5ffa128b6bfb90d2a8ca19e872e7fe1))
* **images:** 缩短卡片缩略图地址处理并隔离图片存取依赖 ([dc395ce](https://github.com/wenxig/pilinarafuture/commit/dc395cee1ce79b853a46d0c16c70c6a4f7726f18))
* **performance:** 单次遍历帧和事件并按微秒值计算精确分位数 ([21abc87](https://github.com/wenxig/pilinarafuture/commit/21abc8798129c42918fab17db4234a5f10870f26))
* **performance:** 在后台汇总长录制并隔离清除前的过期结果 ([063b1bb](https://github.com/wenxig/pilinarafuture/commit/063b1bbb8fd0eba162614c086b6bf62811f47e18))
* **player:** 小窗转场复用视频布局并支持连续缩放与贴边 ([103da45](https://github.com/wenxig/pilinarafuture/commit/103da455af2a6c2440356617d40f771020719716))
* **replies:** 以完整输入值复用过滤判定并移除逐行序列化 ([8339fb4](https://github.com/wenxig/pilinarafuture/commit/8339fb459120b5f84c7acedbff0da86fb4439ea0))
* **replies:** 共享分批建立的本地反馈索引并跟踪导出和撤销 ([89fbaf5](https://github.com/wenxig/pilinarafuture/commit/89fbaf51727171218dfce7e6596464150daf5d2a))
* **replies:** 合并发送者检测并分段追踪排队与推理 ([336277d](https://github.com/wenxig/pilinarafuture/commit/336277dfab04f71ebaf5fa68f9febc165a1524c6))
* **replies:** 增量去重评论并统一深层对话交互与翻译状态 ([daa7804](https://github.com/wenxig/pilinarafuture/commit/daa78043511d4b53f6d23af4111c113666ee7a45))
* **replies:** 复用已加载的标记状态并延迟创建详情动效 ([4b2c119](https://github.com/wenxig/pilinarafuture/commit/4b2c119649c6d1a2f6e1e99da2e60a14ac80b3b8))
* **replies:** 将大批反馈首轮索引让到后续事件 ([ed9b862](https://github.com/wenxig/pilinarafuture/commit/ed9b862818f9b370a670dffcb02bf6745465e542))
* **replies:** 将评论高亮交给可见行并在静止期间暂停调度 ([da92187](https://github.com/wenxig/pilinarafuture/commit/da92187622b6a3b92534c1d4b03b9befea15ad72))
* **replies:** 用 Rust 后台流式校验已安装与新下载的模型文件 ([9d0b431](https://github.com/wenxig/pilinarafuture/commit/9d0b4310659de40a7e505cca887db120f0d5f3ed))
* **search:** 复用已编译的筛选规则并单次扫描标签 ([774f9f9](https://github.com/wenxig/pilinarafuture/commit/774f9f93d1dcd0ec93bc88aeaeb898b80b521031))
* **settings:** 复用字段位置并统一批量写入和重置逻辑 ([b8458cb](https://github.com/wenxig/pilinarafuture/commit/b8458cbf1e6c70338a081b64697222f5c7146fbf))
* **subtitles:** 按首字匹配口头语并在写入字幕时完成过滤 ([e191fe1](https://github.com/wenxig/pilinarafuture/commit/e191fe1b869ed69db514d00fe9384a92ea45ded9))
* **test:** 分批执行原生和轻量引擎测试并逐文件核验结果 ([00274ec](https://github.com/wenxig/pilinarafuture/commit/00274ec514fb5fb13ca027f054c67f5dadf55d0c))
* **test:** 隔离重磁盘写入并只在更改搜索备注后清理 ([50368c8](https://github.com/wenxig/pilinarafuture/commit/50368c83f457ab262b835c0bce8d7e9ecbf34749))
* **ui:** 精简推荐菜单和评论按钮并保留墨水反馈与键盘操作 ([4154d7e](https://github.com/wenxig/pilinarafuture/commit/4154d7e764a96c39d7d3065666a3bb4338b02ae6))

### Code Refactoring

* **accounts:** 串行提交账号分配并隔离登录后的网络和浏览器操作 ([51b7def](https://github.com/wenxig/pilinarafuture/commit/51b7def936f957d76b72d9a07df80a7f0866b451))
* **accounts:** 从账号类型中分离无凭据请求标记 ([a561167](https://github.com/wenxig/pilinarafuture/commit/a5611673140c5cb025f381c894c19a69273bcd2d))
* **accounts:** 原子切换账号用途并即时应用无痕搜索策略 ([8bf89e3](https://github.com/wenxig/pilinarafuture/commit/8bf89e36b85047f0a4618f5e2326c2b7084f52be))
* **accounts:** 将本地标识与协议头构造移出登录和界面工具 ([effc35b](https://github.com/wenxig/pilinarafuture/commit/effc35b1d0b8f9d6bc40dca25cfa8e9609152661))
* **accounts:** 类型化登录响应并隔离表单提交与短信时效 ([2822e71](https://github.com/wenxig/pilinarafuture/commit/2822e71a07d2bd0fe9e178846b396af89f6eee07))
* **accounts:** 绑定资料编辑会话并保护改名与头像上传的提交结果 ([07629d1](https://github.com/wenxig/pilinarafuture/commit/07629d14c0bd448bcab0aefbdb97afabcc493c39))
* **accounts:** 让账号选择按弹窗草稿提交并拒绝已失效的选择 ([366e355](https://github.com/wenxig/pilinarafuture/commit/366e35542759923fa74b273a14fee2369ce0fb69))
* **accounts:** 让资料会话统一管理账号切换缓存与并发刷新 ([8c03689](https://github.com/wenxig/pilinarafuture/commit/8c03689e503b7eeb9e9f956ad85fbe2524edf1f0))
* **api:** 归拢散落的既有地址并合并重复取消订阅请求 ([5ea39c4](https://github.com/wenxig/pilinarafuture/commit/5ea39c415508b540c48e5a9ea4b2372e8430b0db))
* **app:** 分离服务启动、桌面窗口与装配并记录首帧前各阶段 ([4373e99](https://github.com/wenxig/pilinarafuture/commit/4373e995e2180d2bb4274af5a018afe85b5dc877))
* **app:** 由根节点协调后台保存与桌面和定时退出 ([154763f](https://github.com/wenxig/pilinarafuture/commit/154763f283a6b3e2ee4e6e1af13485770bc15f6a))
* **article:** 统一正文回退和重试并阻止退出后的后续请求 ([e7b9f34](https://github.com/wenxig/pilinarafuture/commit/e7b9f347bca9cb355229a8d9077cde8d64885b50))
* **audio:** 按选中分段解析音轨并过滤空地址和无效候选 ([3d3be63](https://github.com/wenxig/pilinarafuture/commit/3d3be63fb7e2ddcf75a7921e7ed67f8568779931))
* **audio:** 接通听视频会话和播放列表并保护退出与切歌时的原视频进度 ([83b66ed](https://github.com/wenxig/pilinarafuture/commit/83b66ed8c225145c165a0f2fd7c7f4037a8ed007))
* **audio:** 由页面持有音频会话并限定进度回写来源 ([579f1f2](https://github.com/wenxig/pilinarafuture/commit/579f1f2d0569d2a947c19770cb1ea1bdc191551f))
* **cdn:** 合并节点测速与偏好并在关闭对话框时取消传输 ([1ffad36](https://github.com/wenxig/pilinarafuture/commit/1ffad3605ed9fd56516f8d4e7f80a42be048743a))
* **chat:** 分离出站上下文并记录首段和整次回答耗时 ([16956c1](https://github.com/wenxig/pilinarafuture/commit/16956c117e78ee10474db84d0d96b4d9a9653777))
* **chat:** 分离分集字幕读入并限制并发与主线程占用 ([0594485](https://github.com/wenxig/pilinarafuture/commit/05944857ba361309c229a14ffd384ec1f7d8edf3))
* **chat:** 视频会话按需持有对话并按最新分集目录解析时间戳 ([73f1ca5](https://github.com/wenxig/pilinarafuture/commit/73f1ca5a795ee14109cd438f59004d0bc5a8f5e9))
* **coins:** 统一投币确认结果与动画时钟并遵循减弱动态效果 ([821355f](https://github.com/wenxig/pilinarafuture/commit/821355f11c987cf653460d7faebc36299c9a9a7a))
* **danmaku:** 串行提交后台归档事务并等待已接收的数据落盘 ([7aa502c](https://github.com/wenxig/pilinarafuture/commit/7aa502cb6e017d293ced548eeef430f0c35d4772))
* **danmaku:** 以单次任务快照驱动归档标签并隔离选择刷新 ([d0aa2eb](https://github.com/wenxig/pilinarafuture/commit/d0aa2eb959b230c47f62f3dd24000ea03a827725))
* **danmaku:** 分离合并任务和显示样式并让快捷设置同步生效 ([647edfb](https://github.com/wenxig/pilinarafuture/commit/647edfb12a238aa9fdac195f381d04ddd78f9cee))
* **danmaku:** 分离归档请求与调度并在退出时安全取消后台任务 ([e5f18cb](https://github.com/wenxig/pilinarafuture/commit/e5f18cb8f467ef6262b5448d7b692baf0cab3b99))
* **danmaku:** 异步合并历史窗口与在线分段并仅重绘画布 ([6483f87](https://github.com/wenxig/pilinarafuture/commit/6483f87e252c25d8824e42d7c4fefc2e7e311d51))
* **danmaku:** 拆分弹幕身份数据与画布点赞标记 ([538f88f](https://github.com/wenxig/pilinarafuture/commit/538f88f85a12bae4abfc91641f474c0b641215f0))
* **danmaku:** 统一在线与离线分段合并并独立记录合并耗时 ([8590502](https://github.com/wenxig/pilinarafuture/commit/8590502193b33efa11719f11f026c261f76e775a))
* **danmaku:** 统一浮层与列表互动状态并按发送时的账号和分段确认操作 ([ec8f48b](https://github.com/wenxig/pilinarafuture/commit/ec8f48b0ef802254f8a0ed7b5e01b5d9599dff09))
* **danmaku:** 让播放会话持有原始分段并共享弹幕密度读取 ([186bd32](https://github.com/wenxig/pilinarafuture/commit/186bd32e2c1ff348e0f03656defb9b08ec2fed20))
* **design:** 复用 Material 列表布局并保持键盘与菜单操作 ([3521e54](https://github.com/wenxig/pilinarafuture/commit/3521e54ff993a9b4f30f902f730c33aac5920630))
* **design:** 按内容实时测量折叠顶栏并同步命中、减弱动效和读屏范围 ([8a1816e](https://github.com/wenxig/pilinarafuture/commit/8a1816e318ccaee8792a6b45872e4af05bddc598))
* **design:** 统一主题与交互动效组件并检查设计层依赖边界 ([0d233b6](https://github.com/wenxig/pilinarafuture/commit/0d233b661333fc1bb102d2b33fd40e5a711e43d2))
* **diagnostics:** 限定播放日志字段并同步显示模式偏好与系统状态 ([fda7dec](https://github.com/wenxig/pilinarafuture/commit/fda7dec1bd426d073ba7f8e8975e9ddc2ce07291))
* **dialog:** 通过局部路由返回确认结果并统一追番与追剧状态 ([a3706ef](https://github.com/wenxig/pilinarafuture/commit/a3706effeff656b5a6cb4039a5bb61cf65a95c8e))
* **discovery:** 统一多源推荐、内容过滤与短视频翻页并隔离账号请求 ([6e36ec3](https://github.com/wenxig/pilinarafuture/commit/6e36ec37c2833ee7c1413ba3c018c7db6debe0a4))
* **display:** 统一横屏预览与拖动编辑并同步直播浮层设置 ([5746fb0](https://github.com/wenxig/pilinarafuture/commit/5746fb0e48dc3b183c3f8a0850c72d776ba54e39))
* **domain:** 分离离线文件约定和标识符并移除模型间接界面依赖 ([1235b96](https://github.com/wenxig/pilinarafuture/commit/1235b96e8887bc2a73c1ef25d32168fbbd25f92d))
* **domain:** 统一加载和失败类型并由界面决定是否提示 ([9dd3c6d](https://github.com/wenxig/pilinarafuture/commit/9dd3c6d864fee6cb4dd55b2910bb165463d9e413))
* **downloads:** 串行移交下载任务并等待音视频和元数据写入完成 ([c960925](https://github.com/wenxig/pilinarafuture/commit/c96092528d3376fde812bbf303052ae6584b2a80))
* **downloads:** 在应用树托管离线会话并合并进度与文件批量删除流程 ([5019aa6](https://github.com/wenxig/pilinarafuture/commit/5019aa6dd9b32b70fe4438c94054e0694eac2d00))
* **download:** 共享线性构建的缓存索引并消除文件夹和续播服务互依 ([2c12041](https://github.com/wenxig/pilinarafuture/commit/2c120417de250b902312b9518bd0f282ff1a0d22))
* **download:** 后台扫描目录并一致切换任务队列与手动分组 ([37bd1bd](https://github.com/wenxig/pilinarafuture/commit/37bd1bdf490c114643318a4e0d79303e4d56fb1a))
* **download:** 拆出条目交互并禁止数据模型依赖页面和路由 ([9b6bbf9](https://github.com/wenxig/pilinarafuture/commit/9b6bbf9cd2fce6f677e812aa194c899a7b4ed86e))
* **download:** 按可用宽度排列缓存选项并移除面板强制刷新 ([4e6cce4](https://github.com/wenxig/pilinarafuture/commit/4e6cce41ce925aa5b5b117b049321c264292d9cc))
* **dynamics:** 共用投票与预约表单并按选项隔离上传和异步提交 ([8d6b96c](https://github.com/wenxig/pilinarafuture/commit/8d6b96c77f74d395936c25406faaedce2e40cda5))
* **dynamics:** 共用话题与提及选择器并隔离输入草稿和分页 ([b1143fd](https://github.com/wenxig/pilinarafuture/commit/b1143fd1100c3b1e01b0542308631f6ccf16a62b))
* **dynamics:** 分离动态可见性规则并阻止过滤后重复翻页 ([8abae89](https://github.com/wenxig/pilinarafuture/commit/8abae89227c57eb10c9d5d91f797eb5f9aad88f4))
* **dynamics:** 按登录实例分发动态变更并按原始标识合并刷新结果 ([7982a5a](https://github.com/wenxig/pilinarafuture/commit/7982a5a4c9d4ee60a69eacfc773712ffca8e53af))
* **dynamics:** 统一动态媒体与文字交互并按图片隔离手势 ([4a2e6d1](https://github.com/wenxig/pilinarafuture/commit/4a2e6d18e420dda749ffcce9d25b17deea447eb8))
* **dynamics:** 统一发布和编辑请求并在转发确认后再评论 ([3e79162](https://github.com/wenxig/pilinarafuture/commit/3e79162583b8308b81a8049e0da0391e2334e4fd))
* **dynamics:** 让动态和关注列表独立持有请求并同步已确认的变更 ([d4cbff9](https://github.com/wenxig/pilinarafuture/commit/d4cbff9911356e8a56196d68b2f0a48583876f1d))
* **editor:** 以原生编辑器和不可变富文本替换框架副本并禁止循环依赖 ([77a85ff](https://github.com/wenxig/pilinarafuture/commit/77a85ffc84c11e0ec291d12fd95d4ca00a27f9ba))
* **favorites:** 分离收藏夹草稿权限与封面上传并阻止迟到回写 ([4c36ddb](https://github.com/wenxig/pilinarafuture/commit/4c36ddb29e6c7320c638123783dc92c5115d1ce2))
* **favorites:** 合并收藏和稍后再看批量操作并按资源身份确认变更 ([65791aa](https://github.com/wenxig/pilinarafuture/commit/65791aa47e749f713495cfb112dca6e40a52b388))
* **favorites:** 视频音频和短视频共用独立收藏草稿与提交保护 ([380038a](https://github.com/wenxig/pilinarafuture/commit/380038a9b7a6502a48b6c350fe6523cb6f2e89cd))
* **favorites:** 统一专栏话题课程移除流程并让返回结果按内容身份生效 ([b982371](https://github.com/wenxig/pilinarafuture/commit/b982371336d5342b6a5a6a396b1b74cd5fe32627))
* **favorites:** 统一按账号和资源类型取消订阅并防止旧分页复原条目 ([aebafa5](https://github.com/wenxig/pilinarafuture/commit/aebafa5f6378db13b2dad8608a433082297b74a4))
* **favorites:** 追番和追剧按页面同步观看状态并分离多选删除能力 ([8a39f19](https://github.com/wenxig/pilinarafuture/commit/8a39f19e423bb61f5b7d9cb16ca75ad64544203e))
* **features:** 将业务反馈从协议层移至交互入口 ([e0998b1](https://github.com/wenxig/pilinarafuture/commit/e0998b16fac7dec1054b0d5f4b96b40c623146b0))
* **features:** 解除跨业务依赖环并持续检查辅助库中的回路 ([582e871](https://github.com/wenxig/pilinarafuture/commit/582e8712fbe39402e16785670ee4a1fdd55ebd4d))
* **filters:** 显式传递搜索与直播可见性并隔离预览数据 ([f6d2c77](https://github.com/wenxig/pilinarafuture/commit/f6d2c776c3ea6ff84e38379dd2a238a6bcad8d85))
* **filters:** 统一关键词解析校验和匹配并避免记录表达式 ([bf1e2a2](https://github.com/wenxig/pilinarafuture/commit/bf1e2a2cb1563f4a8616c7a8a6856cc15faf0769))
* **grid:** 使用原生网格并按当前文字方向与比例计算图文卡片 ([7b98f41](https://github.com/wenxig/pilinarafuture/commit/7b98f41a7dbdfb676d272dd3e9946571e605027a))
* **history:** 分离会话读写并在分类和搜索间同步已确认的历史变更 ([9a00eb0](https://github.com/wenxig/pilinarafuture/commit/9a00eb019728fa2819df011667ed4296aa0cf12a))
* **home:** 由主导航和首页逐层分发刷新并让每个标签页持有独立状态 ([f7fbfa6](https://github.com/wenxig/pilinarafuture/commit/f7fbfa6296629426c26b48475ec557da51d896e7))
* **http:** 共用跨平台解码器并校验 gRPC 消息帧边界 ([9964bcd](https://github.com/wenxig/pilinarafuture/commit/9964bcd840e759e214c895a7c37d3e99eb21c3ec))
* **http:** 分离请求执行与界面反馈并分类传输错误 ([b921aa0](https://github.com/wenxig/pilinarafuture/commit/b921aa0ec6e237597dda8a5554500200d48f2ea2))
* **http:** 统一业务响应解析并记录解码耗时 ([9d44d0b](https://github.com/wenxig/pilinarafuture/commit/9d44d0bb2a8b6bc5b50f34cade80b1c75223b806))
* **http:** 统一复杂响应解析并保留业务错误码和分类 ([7bb450d](https://github.com/wenxig/pilinarafuture/commit/7bb450dc3249d3c1ca7b9649eaee51396db69fb1))
* **http:** 统一管理请求客户端和网络切换时的双连接池 ([3f63f42](https://github.com/wenxig/pilinarafuture/commit/3f63f42a1b4f1df0910c44da15532aa93902a5ae))
* **interactions:** 统一动态评论与投票的交互状态并隔离跨账号回执 ([6c672f2](https://github.com/wenxig/pilinarafuture/commit/6c672f24e7907b41a877643bc9248c9ecd2bf811))
* **later:** 按页持有延迟创建的标签模型并隔离排序和选择状态 ([5711dcc](https://github.com/wenxig/pilinarafuture/commit/5711dcc791223d3511c638063a5849420fa7a8d2))
* **live:** 分离勋章面板生命周期并同步已确认的佩戴结果 ([679b763](https://github.com/wenxig/pilinarafuture/commit/679b7635c9aaf2e0e45debc3cf9050a9e5a5334d))
* **live:** 合并小窗接管路径并按引用来源释放播放器 ([438e903](https://github.com/wenxig/pilinarafuture/commit/438e903871f0c0574893c5554ebd8534218bea20))
* **live:** 按会话管理直播连接并按帧更新有界聊天列表 ([5c13189](https://github.com/wenxig/pilinarafuture/commit/5c13189e1df67a37fa990dbb44fc28d96fa238d2))
* **live:** 按当前线路快照选择播放与投屏源并复用节点设置 ([bbe98c8](https://github.com/wenxig/pilinarafuture/commit/bbe98c80e45d4198d532bc0b9a2cc8e28d42de41))
* **live:** 按房间与规则标识同步屏蔽列表并隔离迟到的结果 ([31fae7b](https://github.com/wenxig/pilinarafuture/commit/31fae7be5bbc28616408093b9553c41eb86caa3b))
* **live:** 按房间管理消息连接并阻止退出后重建旧订阅 ([9589d9d](https://github.com/wenxig/pilinarafuture/commit/9589d9db78ee2a97c28037f8129f8682d1c74735))
* **live:** 按登录实例串行处理佩戴选择并拦截过期的自动请求 ([c350ba8](https://github.com/wenxig/pilinarafuture/commit/c350ba87c0cddf9c283d24ded3836bd20e75c1ef))
* **live:** 解耦消息帧协议并按长度迭代解析合并弹幕 ([4a46860](https://github.com/wenxig/pilinarafuture/commit/4a46860059eeb888f9e9afd4c05200485bbd779e))
* **live:** 让每个直播表情面板独立持有请求和标签页 ([61f79f8](https://github.com/wenxig/pilinarafuture/commit/61f79f8a67fa089677dfe2260198cbea5e931b9d))
* **live:** 让页面与小窗显式持有直播会话并按上下文关闭弹窗 ([fcfbe7f](https://github.com/wenxig/pilinarafuture/commit/fcfbe7fc6234d43ea9165f961d03b2b592841b1a))
* **live:** 隔离常用标签编辑会话并用原生拖放和键盘排序 ([379f81f](https://github.com/wenxig/pilinarafuture/commit/379f81f8072a546fae96a45aeeaa7d36c71df41a))
* **logging:** 串行化本机诊断日志读写并安全轮换和释放文件 ([8cd1f78](https://github.com/wenxig/pilinarafuture/commit/8cd1f78f7211ff11c29b030802de9b4d719a4270))
* **login:** 按二维码会话轮询并隔离过期与迟到的扫码结果 ([465519a](https://github.com/wenxig/pilinarafuture/commit/465519ab4355f0c2dede71d529ad3bbc6290cbed))
* **login:** 由页面持有登录流程并隔离二次验证和迟到的表单响应 ([51b82f8](https://github.com/wenxig/pilinarafuture/commit/51b82f88896dc06f1715170456292647194e4be0))
* **login:** 统一网页登录与手动导入的验证和确认边界 ([1cd7616](https://github.com/wenxig/pilinarafuture/commit/1cd76169bd9775594007ce9ffc8a00fe9aa18c79))
* **media:** 由当前页面呈现动态菜单并按最新设置预览图片 ([f48df36](https://github.com/wenxig/pilinarafuture/commit/f48df36dd3d2bdddb85f4dc29a5b0351659f0af1))
* **media:** 统一代理与下载的字节范围解析并拒绝整数溢出 ([ef5f0d8](https://github.com/wenxig/pilinarafuture/commit/ef5f0d8b5e2e2faed940b211716cb7bbb15d514b))
* **media:** 统一投稿与动图导出的时间范围编辑和选项菜单 ([90db273](https://github.com/wenxig/pilinarafuture/commit/90db273b45f726d58da9a663ea29fec8c9a9ec8b))
* **member:** 统一空间排行关系及投稿合集的类型化入口 ([b7518e1](https://github.com/wenxig/pilinarafuture/commit/b7518e107fc8cbbaf71172bc2eef3b0a22614684))
* **mention:** 以列表级选择状态替代模型标记和强制刷新 ([dd5aada](https://github.com/wenxig/pilinarafuture/commit/dd5aada862fcebdc942f2923aab71dbb96a9965b))
* **messages:** 合并私信主页和分组列表并按会话身份确认操作 ([73109d0](https://github.com/wenxig/pilinarafuture/commit/73109d09fdc6827ee1764a68c52180e34d737747))
* **messages:** 按会话绑定屏蔽词读写并按服务端上限编辑 ([6ee746f](https://github.com/wenxig/pilinarafuture/commit/6ee746fc49c2f397ba3304819f7dcc4a631d8d9a))
* **messages:** 按会话绑定聊天选项并独立提交显式开关状态 ([185e39e](https://github.com/wenxig/pilinarafuture/commit/185e39e120531c608a42920e7b0d147e921ec8f3))
* **messages:** 独立私信分享会话并按收件人与内容确认重试 ([5e80e75](https://github.com/wenxig/pilinarafuture/commit/5e80e757bd43c5ec17cd39ec3b584c34f2143beb))
* **messages:** 隔离账号会话并按消息标识处理通知和私信 ([4f80388](https://github.com/wenxig/pilinarafuture/commit/4f80388340307f164e74f17d8efa26e61562410e))
* **mine:** 按账号重置分区数据并随个人页释放所有请求 ([45b013d](https://github.com/wenxig/pilinarafuture/commit/45b013dbe5655217710c6ac8a1b95fe954e0afc8))
* **models:** 将请求选路和异常提示交还网络与交互层 ([3d661b7](https://github.com/wenxig/pilinarafuture/commit/3d661b797d0f16a26ab8899567b90893237c26e2))
* **models:** 消除四组循环引用并检查传递依赖 ([6e85bcd](https://github.com/wenxig/pilinarafuture/commit/6e85bcd813b75b1a7ff0a07f4baa056acc785f6c))
* **models:** 移除控件和播放器依赖并复用封面进度显示 ([1c1333f](https://github.com/wenxig/pilinarafuture/commit/1c1333f47da21e4dc68febd134f3ed506645d0c1))
* **motion:** 复用顶底工具栏显隐进度并隔离收起后的焦点与动画 ([a2a1c5a](https://github.com/wenxig/pilinarafuture/commit/a2a1c5ac1e19f3e1838a79c95ac9f90a6b1a2275))
* **motion:** 由主题统一十七种页面转场并保留平台返回手势与既有设置编码 ([ef47319](https://github.com/wenxig/pilinarafuture/commit/ef47319d7c9260f9258a8a61d129d7b040eb26a7))
* **motion:** 统一滑块和播放音量入口并隔离视频顶部与滚动物理状态 ([ca26b93](https://github.com/wenxig/pilinarafuture/commit/ca26b938c7765f8936fa825be21fc7dcce8f6f43))
* **motion:** 统一边缘和面板拖动的指针竞争与取消处理 ([113d6fd](https://github.com/wenxig/pilinarafuture/commit/113d6fd222e1a5c43816b979c8c43fb17d731c04))
* **motion:** 让局部面板独立持有返回记录并通过绘制变换完成进出场 ([b94758f](https://github.com/wenxig/pilinarafuture/commit/b94758fb49963bb2029f4989527184193ce75f34))
* **motion:** 让播放按钮与展开控件共用可中断的弹簧进度 ([14b757d](https://github.com/wenxig/pilinarafuture/commit/14b757d340df04b0c302520a23888b13734dff8c))
* **music:** 隔离同曲推荐列表并避免光标变化重复筛选 ([f02b3ae](https://github.com/wenxig/pilinarafuture/commit/f02b3ae0792c36a806417a721db2de3852e69543))
* **navigation:** 文章下载私信和评论引用等入口使用本地导航与类型化返回值 ([a0958a6](https://github.com/wenxig/pilinarafuture/commit/a0958a68fc8aeaf618d9a2614af44212d023e9dd))
* **navigation:** 统一剧集定位并将动态和视频入口归还各自模块 ([af76d70](https://github.com/wenxig/pilinarafuture/commit/af76d70c78ca115053f473e4c1a8e755e7a47938))
* **navigation:** 让弹窗与底部面板只结束自身路由并保护异步返回结果 ([ebb454e](https://github.com/wenxig/pilinarafuture/commit/ebb454e5bdd3679ca6321d85e8efc9debca1d554))
* **navigation:** 让页面负责标签和设置分区的装配 ([7bd372c](https://github.com/wenxig/pilinarafuture/commit/7bd372c7718cf96c9320de2d0af8934dedf25c09))
* **pages:** 将空间动态消息和独立列表等三十二个页面的模型交由组件树持有 ([3ce98f1](https://github.com/wenxig/pilinarafuture/commit/3ce98f11f814fc839a5d03184f4ccb1ceea6c2e6))
* **pages:** 拆分评论与直播共用组件并禁止页面分组循环依赖 ([03f044a](https://github.com/wenxig/pilinarafuture/commit/03f044a62496e1a8c022e4d406a9a928a83d473a))
* **pagination:** 共享列表和详情页的请求生命周期并丢弃失效结果 ([366aaf5](https://github.com/wenxig/pilinarafuture/commit/366aaf52c9eddcd470e425b56136dc9cc89f96e0))
* **paging:** 用页面模型组合列表和详情查询并统一释放与取消 ([4f20f69](https://github.com/wenxig/pilinarafuture/commit/4f20f69aa9d0fa826bfa0485aaab6da8604123dd))
* **panels:** 由直播榜单和视频笔记面板独立持有分页状态 ([483e44e](https://github.com/wenxig/pilinarafuture/commit/483e44e0c235b23d3cf6444084bd4159fb136f44))
* **people:** 分组按身份恢复当前标签并由页面管理关注和联系人列表 ([efeca26](https://github.com/wenxig/pilinarafuture/commit/efeca26b868467f0d1ca73aec020bd9592c5a44f))
* **people:** 按登录会话合并关系查询并保护同一用户的写入顺序 ([e5fa29a](https://github.com/wenxig/pilinarafuture/commit/e5fa29a81dd44132523ec66f5831367cd1cd4bba))
* **people:** 统一关注菜单与分组草稿并按确认结果更新关系 ([4031135](https://github.com/wenxig/pilinarafuture/commit/4031135f21c19b823aa2d3582da657e447286334))
* **people:** 统一只读名单和备注快照并在恢复前校验全部用户 ([b7d36b1](https://github.com/wenxig/pilinarafuture/commit/b7d36b178d4b87065ea3d21f2c3a0986ed192054))
* **platform:** 外部链接直连系统适配器并解除设备信息对页面导航的依赖 ([bc515d1](https://github.com/wenxig/pilinarafuture/commit/bc515d11d4cd256768847f239e69d7883a729fc8))
* **platform:** 将登录和浏览共用的 WebView 环境移出应用入口 ([41adb0b](https://github.com/wenxig/pilinarafuture/commit/41adb0bd36c342fbebfb0ab048459ff8eeb0f3fb))
* **platform:** 由应用接入系统画中画命令并在关闭后解除监听 ([926127d](https://github.com/wenxig/pilinarafuture/commit/926127dc6d79a080a43d23fc8c3a8c0e7323f541))
* **playback:** 建立按实例交接的媒体控制权与音频中断恢复协议 ([99378cf](https://github.com/wenxig/pilinarafuture/commit/99378cfbd37bbbddc86d40125b9b7c412d123405))
* **playback:** 拆分遮罩加载绘制与片段跳过时间轴并记录缓存和分阶段耗时 ([ae9ad23](https://github.com/wenxig/pilinarafuture/commit/ae9ad23961c37ff1e6b2a20fad558f3301025a6a))
* **playback:** 按片源隔离续播保护和历史进度并避免跨剧集串写 ([0b7b680](https://github.com/wenxig/pilinarafuture/commit/0b7b6806d9ae6abee7701e2b76db050b5274e86c))
* **playback:** 按设置变更同步音频滤镜和桌面音量并解除页面互调 ([0380599](https://github.com/wenxig/pilinarafuture/commit/038059900ee01d6987d292cbd018347996725b4c))
* **playback:** 统一多音轨选源与备用线路并按字节拼接媒体片段 ([57fd11a](https://github.com/wenxig/pilinarafuture/commit/57fd11ac19765bfda74a8533ba411ae7e513ca84))
* **playback:** 统一媒体大小探测和弹幕蒙版的进行中任务管理 ([86210d1](https://github.com/wenxig/pilinarafuture/commit/86210d1f8f85df5a319ebf5ee459e69e5a9948ed))
* **playback:** 统一画面参数和音量均衡并隔离解码器增益队列 ([3dd7dff](https://github.com/wenxig/pilinarafuture/commit/3dd7dff3aa9d116a1cf1ecfe4aa0b2976dd5fbe9))
* **playback:** 让播放会话接管后台只听和系统画中画恢复 ([dcf4057](https://github.com/wenxig/pilinarafuture/commit/dcf405752dfd9fe25bd5567627041277499cf10e))
* **playback:** 让播放会话统一接管系统媒体通知与音频焦点 ([1836b69](https://github.com/wenxig/pilinarafuture/commit/1836b69d58ccf69fedad0693b3790dd01759b4be))
* **player:** 共用直播与点播设置并在失焦换片时取消键盘长按 ([9ce5bdf](https://github.com/wenxig/pilinarafuture/commit/9ce5bdf3304f72e45bb9efffaab141750045a960))
* **player:** 合并进度条与画质动作并修复动图导出的暂停恢复和转码清理 ([ea57d13](https://github.com/wenxig/pilinarafuture/commit/ea57d135c15c360145d452b9d8fc872bbd0a10b8))
* **player:** 在分区和自由位置复用同一套播放控件与可见性规则 ([d145df7](https://github.com/wenxig/pilinarafuture/commit/d145df7e2c732a2d44d6c22ad5155ed2f8d9e327))
* **player:** 在视频、直播和音频间复用可中断的播放图标并同步读屏状态 ([d0e7a49](https://github.com/wenxig/pilinarafuture/commit/d0e7a49dea23a32bcf7dc5611d2d6fb06f740cde))
* **player:** 将播放地址和返回事件交还触发操作的页面 ([16f2479](https://github.com/wenxig/pilinarafuture/commit/16f24795b09ce60e8d9dc533706b7c25ad2511a9))
* **player:** 按会话管理自动播放与全屏画质升级 ([b122baa](https://github.com/wenxig/pilinarafuture/commit/b122baa75eca7fdcac8628f9a4b8ccbf3841a347))
* **player:** 按会话管理音量反馈与保存并收回亮度监听 ([f35326f](https://github.com/wenxig/pilinarafuture/commit/f35326fb6461db0bafcf2f52a460234222bf8244))
* **player:** 按内容类型共用选集规则并等候列表翻页后处理片尾 ([1dcd7de](https://github.com/wenxig/pilinarafuture/commit/1dcd7decaa0ace2cc3327d45570329a4252bc35b))
* **player:** 按可见性管理控制栏电量监听和分钟时钟 ([e80af74](https://github.com/wenxig/pilinarafuture/commit/e80af74c1f61e4703b5186998a42ed7543dd1e72))
* **player:** 按实际网格裁切进度预览并统一手势提示和过期请求处理 ([dd3a434](https://github.com/wenxig/pilinarafuture/commit/dd3a434d0b381b3ae70b93fd13a2cf27f903ef8c))
* **player:** 按播放源管理截图预览并统一 PNG 编码与资源回收 ([ff2e337](https://github.com/wenxig/pilinarafuture/commit/ff2e33735a68dc0dbf882801ed96c492783f9a26))
* **player:** 独立全屏布局模型并兼容保存自由位置和吸附偏好 ([ce1ed9b](https://github.com/wenxig/pilinarafuture/commit/ce1ed9bfb5a66b73d864ef40b0e8c8c822c71158))
* **player:** 独立进度图表并在播放进度变化时复用弹幕曲线 ([ecfeb9c](https://github.com/wenxig/pilinarafuture/commit/ecfeb9c6e1fa8ab4a5d512a6244b010479c13ad4))
* **player:** 用单一动画控制器接管旋转、缩放还原和手势惯性 ([2426308](https://github.com/wenxig/pilinarafuture/commit/24263082b3301321fc6e1029a30a93a226daa393))
* **player:** 用页面注入的控件解耦直播与点播并统一布局和弹幕菜单 ([9f1378f](https://github.com/wenxig/pilinarafuture/commit/9f1378fd8d9f8655d47924177f300ee310e5f9b8))
* **player:** 统一作者倍速编辑与播放偏好并隔离异步搜索结果 ([937a8af](https://github.com/wenxig/pilinarafuture/commit/937a8af9bbcb2cf135450be192806607bc527a56))
* **player:** 统一定时关闭面板并在视频直播和听书间安全交接 ([fa54bda](https://github.com/wenxig/pilinarafuture/commit/fa54bdafd3e4ba2028680c84a7bff0f2f1285831))
* **player:** 统一视频与直播小窗生命周期并在实际卸载时归还会话 ([4071b67](https://github.com/wenxig/pilinarafuture/commit/4071b67de390fdddb2419463f58990b17bd09f53))
* **player:** 解耦听视频入口与跨媒体解码信息面板 ([aa6267d](https://github.com/wenxig/pilinarafuture/commit/aa6267de2b88fa7685c18aaa9ab9e8a075314408))
* **publish:** 由路由入场驱动焦点并合并重复提交 ([1733bff](https://github.com/wenxig/pilinarafuture/commit/1733bff5daa64d0e17e4c7113d5a82843d207369))
* **refresh:** 松手立即共享加载并用合成变换替代自定义刷新布局 ([a535c48](https://github.com/wenxig/pilinarafuture/commit/a535c488cd6250dd032bc9583b00fb6c2cd98279))
* **replies:** 依序重置与释放本地模型工作线程 ([7bafb2b](https://github.com/wenxig/pilinarafuture/commit/7bafb2b8fd0c1ff6364093103d73400b1749c313))
* **replies:** 区分公开可见性证据并终止重复翻页和过期检查 ([6a7da03](https://github.com/wenxig/pilinarafuture/commit/6a7da033e8c57a71f4531a628a700a6112a3b243))
* **replies:** 合并回复编辑流程并按播放会话隔离时间戳截图和定位 ([492599d](https://github.com/wenxig/pilinarafuture/commit/492599d3c072cbdc335caebbe57ebd25e480e1b8))
* **replies:** 合并对话树索引并统一正文解析、过滤记录和发布会话 ([6cf5305](https://github.com/wenxig/pilinarafuture/commit/6cf530500e2877d3a735f37148a08a04c6dd3bab))
* **replies:** 将评论定位目标与单次高亮状态分离并保留原始路由 ([6a6e81d](https://github.com/wenxig/pilinarafuture/commit/6a6e81da2b99f4d0dca4540ea749f7d869e4be5b))
* **replies:** 将评论规则与存储监听分离并按需编译 ([334ddc3](https://github.com/wenxig/pilinarafuture/commit/334ddc397267da813c1c08e50797992109d925c9))
* **replies:** 独立编排单条审核与原生模型调度并覆盖策略边界 ([69b5b7b](https://github.com/wenxig/pilinarafuture/commit/69b5b7bd4d485f1f39afde3c3510d0ec58cf7028))
* **replies:** 统一按评论身份定位并隔离嵌套列表滚动 ([a4eebac](https://github.com/wenxig/pilinarafuture/commit/a4eebac05c1a170e178dfd132057b8a3ef3c2da4))
* **replies:** 统一校验检测预设并响应配置恢复 ([c9f7633](https://github.com/wenxig/pilinarafuture/commit/c9f7633e804008c44501c5b501628bdcae60cc0f))
* **replies:** 统一评论与子回复菜单并隔离复制和本地屏蔽 ([92b3fa9](https://github.com/wenxig/pilinarafuture/commit/92b3fa9b4c8d970a59680b364d56a0e425142fe1))
* **replies:** 让页面与播放会话各自持有评论并隔离切集响应 ([5c9d01d](https://github.com/wenxig/pilinarafuture/commit/5c9d01dd0cad6617fb4653bb2ddc9d2a50952549))
* **replies:** 隔离反馈存储与导出界面并复用已打开的本地表 ([693fade](https://github.com/wenxig/pilinarafuture/commit/693fade96a04b46fc3e1046d61e62a6656853b84))
* **replies:** 隔离评论写入与本地存档并统一备份转换 ([ec0ffa5](https://github.com/wenxig/pilinarafuture/commit/ec0ffa5dc4465e514228832fe21e4ab030de13a4))
* **reviews:** 统一短评评分与互动并在拖动取消时保留原分数 ([d60d077](https://github.com/wenxig/pilinarafuture/commit/d60d077c05b27f1b0169bf6e11258745abdfe45c))
* **router:** 全面切换到 Flutter 原生路由并移除 GetX 依赖 ([d6edb86](https://github.com/wenxig/pilinarafuture/commit/d6edb863b305a4673005228c1c522d5a1c8b3a6e))
* **router:** 分离平台监听和链接分发并校验跳转域名及时间参数 ([712a150](https://github.com/wenxig/pilinarafuture/commit/712a150c9bfe0cbd014d01a7abeaa2cd83c286e5))
* **router:** 按实际页面栈判断小窗交接并从类型化页面恢复参数 ([7632b44](https://github.com/wenxig/pilinarafuture/commit/7632b44ec7b0f0e406f5111db1cd157defd8d0f2))
* **router:** 显式传递音频队列音乐推荐及圈子和记录页参数 ([782459b](https://github.com/wenxig/pilinarafuture/commit/782459b9709a053ff7e57b2b250654a85e3baf48))
* **router:** 用类型化会话入口统一评论详情导航并标记性能场景 ([e0efcbe](https://github.com/wenxig/pilinarafuture/commit/e0efcbe0dc2f065e43a38ba46bd22c96ebb6a637))
* **router:** 由应用注入页面工厂和深链接解析并隔离装配层 ([77e6aa2](https://github.com/wenxig/pilinarafuture/commit/77e6aa20bf29b3eb4deae0d8b95f4cbf306a5782))
* **router:** 移除全局参数同步并按页面访问记录场景 ([2be48d9](https://github.com/wenxig/pilinarafuture/commit/2be48d93dc053c65ab14f5339eca03b457f6e771))
* **router:** 给收藏与稍后再看搜索和消息详情提供类型安全的私有路由 ([a6d8555](https://github.com/wenxig/pilinarafuture/commit/a6d8555466d2ae1580dad7b64786a56591a821aa))
* **router:** 隔离浏览器投屏关注搜索与导航编辑页的会话参数 ([02a94c3](https://github.com/wenxig/pilinarafuture/commit/02a94c317b644dadd3218bf60719e7a5f6fc92ce))
* **routes:** 按路由名称生成稳定导入别名并校验冲突 ([9a8ef64](https://github.com/wenxig/pilinarafuture/commit/9a8ef647f5c2336949d2c9a55f451c9845b66516))
* **runtime:** 统一隔离线程通信并保护弹幕合并的取消与故障恢复 ([895b921](https://github.com/wenxig/pilinarafuture/commit/895b9217466ed61616cc6afb656a46b5712e1e09))
* **runtime:** 隔离刷新和选集操作并在换源时撤销播放器重试 ([acc51c8](https://github.com/wenxig/pilinarafuture/commit/acc51c818a9783fe0e8fb4ae30e9d6a18926b97c))
* **search:** 三类筛选共用面板并支持按用户昵称过滤 ([485cf55](https://github.com/wenxig/pilinarafuture/commit/485cf552e0546415f999f17642efd54756d1504d))
* **search:** 为收藏关注历史稍后再看和下载隔离搜索草稿与已提交查询 ([ec45661](https://github.com/wenxig/pilinarafuture/commit/ec4566100adb5028dc5bda8c5e1469a43a05877a))
* **search:** 以类型化查询保留分类参数与完整自然日筛选 ([d0509c2](https://github.com/wenxig/pilinarafuture/commit/d0509c237a840da9caadbd4208b614face5f81e2))
* **search:** 保留过滤后的翻页入口并隔离账号和评论预览 ([0c98583](https://github.com/wenxig/pilinarafuture/commit/0c985837b63fc6c880e799846525233261130f28))
* **search:** 分类面板由页面拥有并分别维护计数与回顶订阅 ([ba386bb](https://github.com/wenxig/pilinarafuture/commit/ba386bb5290e855e94cf87faeb5eb714731d4a6f))
* **search:** 取消过期查询和订阅并统一搜索响应错误分类 ([f7bb88f](https://github.com/wenxig/pilinarafuture/commit/f7bb88f6b95728375cc0b313a8f9fbfd80149adc))
* **search:** 复用分栏搜索的输入反馈与分页生命周期并移除父子页面反向依赖 ([7031dea](https://github.com/wenxig/pilinarafuture/commit/7031deaab9588074a00cc08c05528a200fe01f67))
* **search:** 按访问隔离输入和搜索标签并同步历史偏好 ([40cd5a9](https://github.com/wenxig/pilinarafuture/commit/40cd5a9131b55f005139495c3e9e0f213f692462))
* **search:** 搜索页和备份共享可订阅的历史存储 ([8ac4a05](https://github.com/wenxig/pilinarafuture/commit/8ac4a05741badf147f147a5b80d9710e5618f881))
* **search:** 番剧索引与热搜按页面持有状态并按筛选条件隔离请求 ([fe99490](https://github.com/wenxig/pilinarafuture/commit/fe99490f60cd2e4a236471db51577958971c86ae))
* **segments:** 按播放会话关闭跳过监听并隔离迟到的片段数据 ([2ac0d42](https://github.com/wenxig/pilinarafuture/commit/2ac0d42168c5c05b83e539509b93002c3605bbe0))
* **segments:** 按视频与分P隔离投稿快照和预览跳转 ([8617996](https://github.com/wenxig/pilinarafuture/commit/8617996b2808f539c96ac0712b336b7fee23eca6))
* **segments:** 让音视频共用有返回值的片段详情和投票流程 ([6f7ba02](https://github.com/wenxig/pilinarafuture/commit/6f7ba02109be9d2a008cb52b9eea3d2c25ae0e51))
* **selection:** 统一列表选择和批量操作并隔离行标记更新 ([88b2117](https://github.com/wenxig/pilinarafuture/commit/88b21175b3bfb75abcd4e5ede12d0c820435e10f))
* **settings:** 合并排序与普通多选对话框并限定设置页的返回作用域 ([81175d1](https://github.com/wenxig/pilinarafuture/commit/81175d1a70121ba44017797b0428c8081c52222a))
* **settings:** 提取布局默认值并统一图片缩放与拖动阈值 ([b624ef1](https://github.com/wenxig/pilinarafuture/commit/b624ef15ef6e35189c11109c55295a55e9a7dd1b))
* **settings:** 收拢空降助手配置和日志展开状态并禁止手动刷新元素 ([54adb90](https://github.com/wenxig/pilinarafuture/commit/54adb90b00758512d02f43d291f08458ff63d444))
* **settings:** 由设置规范统一生成操作枚举和校验规则 ([5ec626f](https://github.com/wenxig/pilinarafuture/commit/5ec626fe2f8bc34783ac2857e2ced074ef30a9de))
* **settings:** 移除静态偏好转发层并按业务统一类型化读写和旧数据回退 ([7cf6141](https://github.com/wenxig/pilinarafuture/commit/7cf614180d2c03fdc5673d37e9569e965483fcd2))
* **settings:** 统一设置检索与局部更新并隔离批量退出的重试范围 ([9d96665](https://github.com/wenxig/pilinarafuture/commit/9d9666546d32e333111992a0fc97459063bb51c7))
* **settings:** 订阅实际变动的设置并移除推荐与搜索页反向查找 ([46eb9a4](https://github.com/wenxig/pilinarafuture/commit/46eb9a4770a9fc7e89d60b70d4cbbd1935cf498c))
* **settings:** 让开关直接使用类型化配置并统一设备默认值和联动规则 ([e5482f7](https://github.com/wenxig/pilinarafuture/commit/e5482f728a07b51d06a9fb3a2762b4af16be8178))
* **settings:** 让弹幕屏蔽和 AI 设置页直接持有模型与标签动画 ([0c34263](https://github.com/wenxig/pilinarafuture/commit/0c342633e2c23f707a4b244abd016fb81172db34))
* **share:** 从来源页传递分享内容并统一评论地址与动态回退 ([86e9a74](https://github.com/wenxig/pilinarafuture/commit/86e9a74d264c5088a19b3fdcd6273f5059f19250))
* **sharing:** 批量保存原图时保留缓存并隔离导出失败 ([c94f2e3](https://github.com/wenxig/pilinarafuture/commit/c94f2e34dc469aaa748b91b3910549f0adbc8ee3))
* **sharing:** 按内容组装分享海报并按评论身份还原楼中楼 ([44d83a4](https://github.com/wenxig/pilinarafuture/commit/44d83a4e1ed288e8abb36dd0d303bfe09c226acf))
* **shell:** 分离跨路由导航状态和页面翻页控制器并统一布局决策 ([963fede](https://github.com/wenxig/pilinarafuture/commit/963fede8ceb4b9a4cff8eaa6a189836f46fe0bb0))
* **shell:** 统一首页子页绑定并隔离搜索、联系人与空间会话 ([c62ccef](https://github.com/wenxig/pilinarafuture/commit/c62ccef7954ef34f46b9f8610c22ec8aa548d656))
* **shell:** 隔离动态与消息角标并按访问和账号使旧查询失效 ([e97c169](https://github.com/wenxig/pilinarafuture/commit/e97c16928d877951e789e3938916726553d1f967))
* **shorts:** 隔离短视频播放会话、首帧确认与互动反馈 ([e52e030](https://github.com/wenxig/pilinarafuture/commit/e52e030084db39cfaf873b7d13c6a57e420e0df0))
* **space:** 分离资料操作与弹窗并阻止迟到的数据恢复旧状态 ([6a0c70f](https://github.com/wenxig/pilinarafuture/commit/6a0c70f706474900e5a6e64be6f23882b7f5ffc2))
* **space:** 归档列表独立持有分页并取消过期的跳页和排序请求 ([bd74b1b](https://github.com/wenxig/pilinarafuture/commit/bd74b1b5599a94532b82560afa56056eae358cce))
* **space:** 空间主页和投稿共享页面内导航并按内容身份恢复标签 ([ababe75](https://github.com/wenxig/pilinarafuture/commit/ababe75a5ddadf956051f64bc0171c0aaacb4fc2))
* **space:** 隔离隐私与举报会话并统一收藏分页和卡片交互 ([ad022a7](https://github.com/wenxig/pilinarafuture/commit/ad022a7ad91834c56537040be4512d840f2bc18c))
* **space:** 预约按确认结果更新并在小屏与大字号下自适应排布 ([bebf078](https://github.com/wenxig/pilinarafuture/commit/bebf07887602dd1484cd4437e152d21c21fd570c))
* **sponsor:** 分离跳过策略并容忍单条无效片段 ([a62dcbb](https://github.com/wenxig/pilinarafuture/commit/a62dcbbf9365345ebaff2190240323d78e0987ce))
* **state:** 以细粒度信号管理设置界面并统一输入防抖与销毁 ([61879ca](https://github.com/wenxig/pilinarafuture/commit/61879cab76e4d90f21cada2d65dbe86695ace3a6))
* **state:** 移除迁移完毕的旧列表和多选控制器基类 ([25524ca](https://github.com/wenxig/pilinarafuture/commit/25524ca35db100acb1d9e250144eb06891581ac3))
* **state:** 迁移各页面至细粒度信号并保留播放器和标签操作的事件语义 ([28a3e5c](https://github.com/wenxig/pilinarafuture/commit/28a3e5c1718b8fad801cfcc6b445418d802e91d4))
* **storage:** 下载元数据与媒体共用校验后替换的文件写入流程 ([dd010ef](https://github.com/wenxig/pilinarafuture/commit/dd010ef1cadb6b6f7697e25a2eb7682fa1f45506))
* **storage:** 分离数据句柄与存储生命周期并注入设置仓库 ([7919944](https://github.com/wenxig/pilinarafuture/commit/7919944c2c5fe47a33ed63c7a7eef8532e86246f))
* **subtitles:** 统一双语字幕编辑精度并隔离控制栏临时避让 ([35a47bf](https://github.com/wenxig/pilinarafuture/commit/35a47bf98f456e8a07a750957c5f8a58d790e25d))
* **subtitles:** 统一各端字幕绘制并让拖动接管避让动效 ([7ed858e](https://github.com/wenxig/pilinarafuture/commit/7ed858eab1a1b329b4ea7855a679ddfe043f75fd))
* **subtitles:** 统一时间码转换和轨道缓存并支持导出本地字幕 ([1c00229](https://github.com/wenxig/pilinarafuture/commit/1c0022951dc0904e8bd7a3e2b1d19d875542eaaf))
* **subtitles:** 隔离双语选轨和异步下载并在切换清晰度时恢复两条字幕 ([3b200b9](https://github.com/wenxig/pilinarafuture/commit/3b200b918e4d5aa334fae03224d2d3844a5dacbe))
* **tabs:** 隔离话题排行直播分区收藏笔记和番剧评论的标签生命周期 ([9deaa67](https://github.com/wenxig/pilinarafuture/commit/9deaa67d5e99b12bf5f2e5f20837d42d34c56b39))
* **theme:** 以稳定预设枚举统一选色解析并移除全局选色器状态 ([b6e5e41](https://github.com/wenxig/pilinarafuture/commit/b6e5e41c1dd7a0cd47ebf21b827bf7cb569638c2))
* **theme:** 用统一主题状态和平台调色板替代页面间同步 ([d9a27c1](https://github.com/wenxig/pilinarafuture/commit/d9a27c178d84700210ac74fe066576d3e1da5752))
* **types:** 开启严格推断并区分页面返回值、无结果关闭和协议响应 ([93b169b](https://github.com/wenxig/pilinarafuture/commit/93b169b10f0eb4cfb4da21425d916956c0f8d139))
* **types:** 开启严格泛型检查并统一直播、搜索与播放入参 ([ab5fdc7](https://github.com/wenxig/pilinarafuture/commit/ab5fdc78ff8e2acdd5369707ac221d2d18b2fc3c))
* **types:** 开启严格转换检查并统一嵌套对象、列表与私信视频解析 ([96c4e67](https://github.com/wenxig/pilinarafuture/commit/96c4e678d442f53c225087854c8f4c931bf81c03))
* **ui:** 合并四处排序编辑并按稳定身份保留分页和离线条目 ([697b6f5](https://github.com/wenxig/pilinarafuture/commit/697b6f5e247b6c8c257a02148eaa0109b31f7cca))
* **ui:** 将封面操作和反馈菜单绑定到调用方导航栈 ([5e927d4](https://github.com/wenxig/pilinarafuture/commit/5e927d40f17da91ef93215bde47acf454d6002f9))
* **ui:** 按用途拆分图片预览视频面板和画中画适配 ([0d375bb](https://github.com/wenxig/pilinarafuture/commit/0d375bb6dcae4f8178fab23945ffcdeab373fa59))
* **ui:** 统一列表加载空态与失败重试并只在阶段变化时淡入 ([3571143](https://github.com/wenxig/pilinarafuture/commit/3571143fb543b0929ff9e8384f991ddd43361a7c))
* **ui:** 统一底部面板关闭把手和读屏语义 ([c894dce](https://github.com/wenxig/pilinarafuture/commit/c894dce90440d2478cd90c283b56e52af724e97a))
* **ui:** 统一窗口缩放与安全区并隔离图片查看器的临时边距 ([c734f36](https://github.com/wenxig/pilinarafuture/commit/c734f36a62c7cf6d8897ebe3b9c101f2ce9e09b3))
* **ui:** 解除公共组件对页面的依赖并统一验证与点赞反馈 ([aa48e18](https://github.com/wenxig/pilinarafuture/commit/aa48e18295dc7ed23c77522d4ebcd676c88c9361))
* **uploads:** 分离投稿会话和分片传输并支持离页查看及取消 ([55e7fc7](https://github.com/wenxig/pilinarafuture/commit/55e7fc76aeaffb11471548775d8d083263e84952))
* **video:** 为简介和播放栏显式传递控制器并删除全局查找扩展 ([46e6c42](https://github.com/wenxig/pilinarafuture/commit/46e6c42af7e057ad1ed89988f1fc1e8613bc1e9c))
* **video:** 分离播放会话的简介契约与离线选集入口 ([462a80d](https://github.com/wenxig/pilinarafuture/commit/462a80d843fe863655ee1dd2d6d723da72c31c60))
* **video:** 原子切换番剧与连播目录并隔离多面板滚动位置 ([82670d2](https://github.com/wenxig/pilinarafuture/commit/82670d24a45acfa2d1fbcaa0dc37a0bae7884694))
* **video:** 按作者隔离投稿窗口并按双向游标合并重叠分页 ([0ac6ec0](https://github.com/wenxig/pilinarafuture/commit/0ac6ec03b8faa14fe41820fef4f2625c08461e74))
* **video:** 由播放会话共享相关推荐并拒绝已过期的自动连播请求 ([3d93e34](https://github.com/wenxig/pilinarafuture/commit/3d93e34245a6743ac3a7033cb163ffe6df10b837))
* **video:** 由页面持有三连手势并分离按压计时与进度动效 ([43f8b9c](https://github.com/wenxig/pilinarafuture/commit/43f8b9ca065e873d1c7634ddf9642664eead74a5))
* **video:** 统一简介和时间点链接的生命周期并隔离搬运绑定操作 ([793ad63](https://github.com/wenxig/pilinarafuture/commit/793ad63fdd7cece65b37ed3cfd71a4cf40291b18))
* **video:** 让分集面板与播放控制共用目录并拒绝过期详情 ([f52fe0d](https://github.com/wenxig/pilinarafuture/commit/f52fe0ddbdf351ed298188132782ae121cbbb9d9))
* **video:** 页面和小窗共享会话并按最后一次卸载释放播放器 ([80404bc](https://github.com/wenxig/pilinarafuture/commit/80404bc5a93f877aa6f74a725e39989163575e48))
* **video:** 页面独立管理标签和可中断的视频高度动效 ([ba79e75](https://github.com/wenxig/pilinarafuture/commit/ba79e758e9b74619a160fc11a5501208aad812c5))
* **viewport:** 按设置变更同步界面缩放并按窗口换算指针坐标 ([0921ad2](https://github.com/wenxig/pilinarafuture/commit/0921ad2f5c2dab0ee519563246fcaf0b45a7d398))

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
