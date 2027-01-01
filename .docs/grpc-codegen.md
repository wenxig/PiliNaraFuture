# 生成 B 站 Protobuf 绑定

首次检出或切换协议版本后，在仓库根目录运行 `vp run grpc`。也可以使用项目指定的 Flutter SDK 直接执行以下命令。

```sh
flutter pub get
dart --packages=.dart_tool/package_config.json tool/grpc/generate.dart
```

这一步只依赖已安装的 Dart 包，无需另装 protoc，也不从 B 站下载协议。生成器会检查输入和全部输出的 SHA-256。生成文件缺失或内容变化时，重新生成并只写入有差异的文件。

- `vp run dev`、`vp run build:web`、发布工作流和本地 iOS 补丁脚本会预先生成绑定。
- `./tool/test.sh --no-pub` 可在编译测试前通过构建钩子生成绑定。
- 直接调用 `flutter analyze`、`flutter run` 或 `flutter build` 前，先完成上述生成步骤。Flutter 的构建钩子可能与应用编译并行执行。

## 更新协议

`tool/grpc/bilibili.pb` 是标准的 `google.protobuf.FileDescriptorSet`，包含依赖和原有字段注释。初始版本从提交 `2a0d4917d` 中各个 `.pbjson.dart` 的二进制描述符还原消息和枚举，从对应 Dart 文件恢复包名、依赖和注释。应用自己维护 RPC 路径和调用逻辑。

使用以下命令导出可读的 JSON，便于对比协议变更。

```sh
dart --packages=.dart_tool/package_config.json tool/grpc/generate.dart --json
```

更新描述集时需保留未修改的定义、所有依赖和原有文件路径。若使用完整的上游 proto 源码，可用 protoc 的 `--descriptor_set_out`、`--include_imports` 和 `--include_source_info` 选项生成描述集。当前生成器只接受消息和枚举绑定，加入服务定义时须先处理额外的客户端和服务端输出。

更新后重新生成并运行 `flutter analyze` 和 `./tool/test.sh --no-pub`。不要直接编辑或提交 `lib/grpc/bilibili/` 下的生成文件。
