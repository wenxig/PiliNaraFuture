# 配置开发

声明源位于 [catalog.json](../settings/schema/catalog.json)，编辑器可关联 [schema-spec.json](../settings/schema-spec.json)。生成的 `K`、分类目录、备份策略和旧键常量来自同一份声明。修改后在项目根目录执行以下命令。

```sh
.fvm/flutter_sdk/bin/dart tool/settings/generate.dart
.fvm/flutter_sdk/bin/dart tool/settings/check.dart
```

## 添加字段

`double` 字段可声明 `precision`（0 到 3）。例如 `"precision": 1` 让滑块按 0.1 调节，手动输入 1.26 保存为 1.3。默认值和上下界必须符合该精度。旧值在读取时四舍五入，下次写入时保存新精度。省略该属性时保留原始精度。声明了上下界的数值读到越界旧值时只使用默认值，保留原始数据。主副字幕的普通与全屏字号保留两位小数，在播放器和设置里均以 1% 为步长。播放器的临时避让只影响显示，设置面板关闭时只提交改动的参数。

将下面的对象放入目标组的 `children`，并在 `assets/i18n/zh-CN.json` 补上标题和描述。目录可继续嵌套。标题、分组和显示顺序可以改变，存储地址应保持稳定。短组平铺或展开，长组与包含子组的目录进入下一页。

```json
{
  "address": "exampleCount",
  "key": "exampleCount",
  "type": "int",
  "default": 3,
  "minimum": 1,
  "maximum": 10,
  "title": "settings.exampleCount.title",
  "description": "settings.exampleCount.help",
  "icon": "tune",
  "backup": "standard"
}
```

`address` 默认指向 setting。前缀 `video.` 和 `localCache.` 指定存储区，其余点分段指向对象内字段。新增对象时同时登记根地址和备份策略。叶子写入会保留兄弟字段。可选的 `platform: mobile` 限制可见平台，`enabledBy` 引用布尔字段的 `key`。使用 `/settings?node=exampleCount` 直接打开字段。节点有显式 `id` 时链接使用该 ID。

```dart
final int count = prefs.read(K.exampleCount);
await prefs.write(K.exampleCount.to(4));
final Stream<int> updates = prefs.watch(K.exampleCount);
await prefs.reset(K.exampleCount);
```

同一存储区多项修改使用 `prefs.writeAll([K.exampleCount.to(5), K.autoPlayEnable.to(true)])`。只提交变化值可用 `writeChanged`。对于由专页决定运行时默认值或需要区分缺失值的字段，声明 `storageType`，通过 `prefs.stored(K.themeMode)` 读取可空值，`K.themeMode.clear` 可清除覆盖。枚举编码使用 `enum` 指定允许的枚举域。运行时生效、权限和复杂排序由对应专页处理。

整数枚举会生成带类型的 `ChoiceKey<E>`，例如 `prefs.choice(K.themeMode, ThemeType.system)` 和 `await prefs.write(K.themeMode.select(ThemeType.dark))`。旧备份继续存序号，新写入会检查枚举范围。已经发布的序号不可调换。

简单字段直接使用生成的键。多字段联动、旧值回退和设备默认值放在 `lib/settings` 中各自业务的 `Settings` 扩展里。读取设置时避免写盘，清理旧字段应随显式保存或迁移完成。测试可为同一个存储实例注入不同的设备参数，验证平台差异。

## 开关与平台默认值

在内置设置页和搜索结果中直接传入生成的布尔键，例如 `SwitchModel(field: K.fullDanmaku, ...)`。声明里的 `default` 支持布尔值，也支持 `"mobile"` 和 `"ios"` 两种设备条件，以及仅在非调试构建默认开启的 `"nonDebug"`。跟随其他开关时改用 `"defaultFrom": "horizontalScreen"`。生成器检查来源类型、互斥和循环。已写入的 true 或 false 始终优先，重置后才恢复跟随。观察者只接收生效值的变化。

原来的 `hideTabBar` 与 `hideSearchBar` 存储地址保持不变，分别对应 `K.hideBottomBar` 和 `K.hideTopBar`。移动端音量百分数与桌面音量上限继续允许旧备份中的整数，读取结果统一为双精度数。

## 按钮和备份

操作节点使用 `action`、`title`、`description` 和 `icon`。新增操作时在 `SettingAction`、生成器及编辑器允许列表登记，并在 `CatalogTile` 绑定处理逻辑。破坏性操作参考 `clearCache` 的确认处理。导入和打开链接都不会自动执行按钮。

只有 `standard` 根地址可参与设置传输。`secret`、`device` 和 `cache` 分别标记凭据、本机状态与缓存。对象中涉及凭据时须另行限制可传输的子字段。完整数据包内的账号、历史等业务文件使用独立流程。

## 高频写入

可覆盖的快照使用 `CoalescingWriter<K, V>`，以目标路径或存储键区分。默认停止写入 100 毫秒后派发，连续更新最多等待 500 毫秒，累计 128 个不同键时提前派发。正在执行的批次会先完成。读取配置可看到排队中的最新值，等待写入返回的 Future 可确认该批次是否成功。使用者应显式处理写入失败。

对于 Hive 这类有独立刷新接口的存储，通过 `sync` 传入底层 `flush`。最后一次修改 5 秒后自动刷新，持续修改时从首次未刷新修改起最多等待 10 秒再排队。刷新与写入串行执行，实际完成时间取决于存储速度。自动刷新失败会记录错误并重新安排刷新。切后台或退出时 `flushAll()` 会立即提交待写数据并等待刷新，包括已经写完但尚未刷新的批次。需要主动确认落盘时等待 `flush()` 或 `close()`。下载元数据文件则在每批合并写入时直接刷新。

追加记录、恢复日志和提交标记需要保留顺序与中间状态，不能使用按键覆盖。滑块的预览节流独立于存储合并。
