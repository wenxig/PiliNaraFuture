# B 站接口依据与交叉核验

2026-12-31 核对。保留现有功能和旧调用。新增或变更接口只以 [BACNext Apifox](https://bacnext.apifox.cn/) 为准。下列项目可帮助排查旧接口差异，不自动授权增加调用或改变请求参数。

## 来源与结论

| 来源 | 命中地址常量 | 用途和限制 |
| --- | ---: | --- |
| [Apifox 公开目录](https://bacnext.apifox.cn/llms.txt) | 48 | 本轮读取 151 份 OpenAPI 页面，按服务地址和路径匹配，另核对请求方法。含多个方法共用一个地址的情况。 |
| [bpi-rs 业务契约](https://github.com/Yuelioi/bpi-rs/blob/6d96bf86e550f2d4d8ec0a0e486a1e2760bbe1e3/docs/api-index.md) | 69 | 推荐优先核对响应结构。匹配到 78 份场景契约，均声明来自该项目的本地探测，69 个常量均有成功样本。其中 46 个未命中 Apifox。该项目另有 [12 月只读复查清单](https://github.com/Yuelioi/bpi-rs/blob/6d96bf86e550f2d4d8ec0a0e486a1e2760bbe1e3/docs/verification.md)，未列出不代表已通过。 |
| [维护版 Python 接口定义](https://github.com/laowumdzz/bilibili-api-python/tree/ce0541cce762b47791a582942f34a5ea7872bec0/bilibili_api/data/api) | 181 | 适合查地址和参数。仓库于 12 月更新，但接口表最近一次变更在 9 月。部分来自批量抽取，覆盖广不等于验证充分。 |
| [Python 对照分支](https://github.com/nooblong/bilibili-api/tree/4789508a93f3a39b7d3c896273309db892a9cc8b/bilibili_api/data/api) | 133 | 与维护版同源。用于比较历史差异，接口定义目录最后提交在 2025 年 12 月。 |
| [JSON 接口注册表](https://github.com/laowumdzz/bilibili-api-registry/blob/5711ba721e1ce1094a5688bc15aa7484eae360e2/README.md) | 160 | 从旧文档自动抽取。只参考结构和来源，不与派生项目重复计票。 |
| [Goooler 文档分支](https://github.com/Goooler/bilibili-API-collect/tree/14536ebb2432c9523a4b28997c97e0ecfaff860d/docs) | 162 | 只对照旧记录。196 份 Markdown 中有 191 份与 1 月的上游快照相同。首页推荐、直播信息、登录信息、历史弹幕四篇仍属这批。 |

基准为本项目 `ba84398f2` 的 `lib/http/api.dart`。排除一条客户端更新地址后有 309 个公开 B 站地址常量，涉及 308 个不同的域名与路径组合。还原四个在消息模块组合域名的地址。静态查询串不参与匹配，路径大小写和域名严格匹配。按常量取六列并集共 183 个命中，126 个未命中。不将同源仓库的数量当成置信度，也不推断其余服务不可用。

上述统计只计算地址。请求方法、认证、参数、业务码和响应类型需要分别核对。Apifox 直接读取每个页面的 `servers` 和 `paths`，SDK 分别读取契约索引与实际请求定义、递归遍历接口 JSON 中的 URL 与方法。Markdown 只接受以引用格式声明的完整接口网址，忽略示例中的字符串。未将 gRPC、页面链接、运行时 URL、外部 CDN、独立脚本和散落在调用点的字面量计入此分母。以下额外抽查也不计入并集。

## 重点场景

- 账号登录态和分 P 列表都有 [导航栏](https://bacnext.apifox.cn/413445059e0.md) 与 [分 P](https://bacnext.apifox.cn/416378334e0.md) 的 GET 说明。登录态已在本项目做过只读验证。没有把账号标识、凭据或原始响应存入报告。
- 历史弹幕在 bpi-rs 的[日期](https://github.com/Yuelioi/bpi-rs/blob/6d96bf86e550f2d4d8ec0a0e486a1e2760bbe1e3/tests/contracts/danmaku/json-read/history-dates/contract.json)与[快照](https://github.com/Yuelioi/bpi-rs/blob/6d96bf86e550f2d4d8ec0a0e486a1e2760bbe1e3/tests/contracts/danmaku/non-json-read/web-history-seg/contract.json)里都能找到 GET、未登录和成功样本。与[本项目一周实测](full-danmaku-benchmark.md)相互印证。该窗口没有验证全部历史日期。
- Web 推荐在 [Rust 契约](https://github.com/Yuelioi/bpi-rs/blob/6d96bf86e550f2d4d8ec0a0e486a1e2760bbe1e3/tests/contracts/video/player-read/homepage-recommendations/contract.json)、[Python 定义](https://github.com/laowumdzz/bilibili-api-python/blob/ce0541cce762b47791a582942f34a5ea7872bec0/bilibili_api/data/api/homepage.json)与[另一份调用实现](https://github.com/cv-cat/BilibiliApis/blob/0234d8188b40314d011358d60424bb88fd291a1f/apis/bili_apis.py)中均为 GET。App 推荐走另外一个域名。直播弹幕连接信息有 [Rust 契约](https://github.com/Yuelioi/bpi-rs/tree/6d96bf86e550f2d4d8ec0a0e486a1e2760bbe1e3/tests/contracts/live/room-interaction-read/danmu-info)，同一索引未命中完整直播播放地址。后者可在 [Python 直播定义](https://github.com/laowumdzz/bilibili-api-python/blob/ce0541cce762b47791a582942f34a5ea7872bec0/bilibili_api/data/api/live.json)核对。
- 弹幕撤回是本轮发现的明确方法分歧。[较早定义](https://github.com/nooblong/bilibili-api/blob/4789508a93f3a39b7d3c896273309db892a9cc8b/bilibili_api/data/api/video.json)标成 GET，[维护版的更正](https://github.com/laowumdzz/bilibili-api-python/commit/9310760e75483a651b9f0dc6e3b30f44f40c3144)与应用现用 POST 一致。只核对源码，没有执行写操作。
- 私信已读回执的应用实现用 GET，[维护版的定义](https://github.com/laowumdzz/bilibili-api-python/blob/ce0541cce762b47791a582942f34a5ea7872bec0/bilibili_api/data/api/session.json)列出 POST。Apifox 未收录。保留旧请求方法，不使用真实账号尝试两种写入。

以上第三方样本均归原项目。没有运行外部项目，也没有向任何资料仓库或第三方服务提供用户凭据。

## 离线校验

地址集中后将 11 个既有字面量纳入清单，并合并了一个重复地址。第二轮又找到两条拼接域名的既有请求，即账号编辑页的资料读取和文章内公式图片。两条都按原地址和方法登记为旧调用，当前清单共 321 项。合并前的 309 项统计保持原口径。清单不包含客户端自身的发布查询。执行以下命令即可复核。

```sh
.fvm/flutter_sdk/bin/dart tool/check_architecture.dart
./tool/test.sh --no-pub test/api_contracts_test.dart test/http/endpoint_test.dart
```

[调用清单](../tool/contracts/bilibili.tsv) 按字段、请求方法、完整静态地址、来源四列保存。`legacy` 仅限已存在的调用，横线标识只参与请求分类的常量。Apifox 末列编号可直接拼为 `https://bacnext.apifox.cn/<编号>.md`。变更须核对页面中的服务器、方法、路径、认证、参数及响应结构，登记对应编号并更新离线用例。

检查器在解析依赖时复用语法树。它会拒绝缺失或变更的地址、直接调用的方法不符以及直接以 B 站字面量或插入已知 B 站域名的字符串调用常规 HTTP 方法的情况。它不会联网，也不验证页面编号的内容。通过变量、封装函数或枚举动态选择的请求、签名参数、响应解析及跨平台浏览器桥接仍需专项测试。
