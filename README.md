# PiliNaraFuture 差异说明

## 用户可见差异

- **互动弹幕**： 全新支持了“投票”和“评分”两种特殊弹幕，还原网页端体验。
- **弹幕点赞标识**：热门弹幕前显示金色大拇指，已点赞为实心，未点赞为空心。普通弹幕仅在你点过赞时显示实心白色大拇指。开启前置合并计数时，图标排在计数前。
- **Android 页面恢复**：从最近任务返回时，如果应用进程已被系统回收，会尝试恢复上次的主页标签和支持的页面，包括视频、直播、搜索结果、收藏和历史记录。可在设置中关闭「恢复上次页面」。
- **UP 主动态已读状态**：按登录账号记住已读状态，UP 主发布新动态后重新显示未读标记。
- **设置迁移**：在「关于 → 导入/导出设置」中可导入兼容的旧版设置。设置导出文件会省略 AI API 密钥和 WebDAV 密码。
- **本地诊断**：在「关于 → 错误日志」中可查看网络请求和音频会话失败等诊断信息。日志文件有大小上限。

完整特性列表见[上游 PiliNara](https://github.com/Starfallan/PiliNara)。

[下载发布版](https://github.com/wenxig/PiliNaraFuture/releases) · [反馈问题](https://github.com/wenxig/PiliNaraFuture/issues)

## 从源码构建

首次检出或切换到协议有更新的提交后，在项目根目录运行 `node tool/generate_proto.mjs`，再运行 Flutter 的测试、分析或构建命令。脚本使用项目的 Flutter SDK（优先 FVM）和 Node.js 自带的 npx，从 `proto/` 生成 Dart 绑定。`vp run dev`、仓库的 VS Code 启动配置和发布工作流都会自动执行此步骤。
