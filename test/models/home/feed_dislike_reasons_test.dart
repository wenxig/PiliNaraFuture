import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/models/home/rcmd/result.dart';

void main() {
  test('非 App 稿件使用 App 通用原因编号且区分反馈编号', () {
    final reasons = ThreePoint.forArchive(ownerName: '测试UP', zoneName: '音乐');
    expect(reasons.dislikeReasons!.map((r) => r.id), [4, 3, 12, 13, 1]);
    expect(reasons.dislikeReasons!.first.name, 'UP主:测试UP');
    expect(reasons.dislikeReasons![1].name, '频道:音乐');
    expect(reasons.feedbacks!.map((r) => r.id), [1, 2, 3, 4]);
  });

  test('缺少频道或 UP 名称时使用通用文案', () {
    final reasons = ThreePoint.forArchive();
    expect(reasons.dislikeReasons!.map((r) => r.id), [3, 12, 13, 1]);
    expect(reasons.dislikeReasons!.first.name, '当前视频所属频道');
  });

  test('保留 App 下发原因和提示，过滤不能提交的选项', () {
    final reasons = ThreePoint.fromJson([
      {
        'type': 'dislike',
        'reasons': [
          {'id': 42, 'name': '服务端原因', 'toast': '服务端提示'},
          {'name': '缺少编号'},
          {'id': 99},
          {'id': 100, 'name': ''},
        ],
      },
      {
        'type': 'feedback',
        'reasons': [
          {'id': 7, 'name': '服务端反馈'},
        ],
      },
    ]);
    expect(reasons.dislikeReasons, hasLength(1));
    expect(reasons.dislikeReasons!.single.id, 42);
    expect(reasons.dislikeReasons!.single.toast, '服务端提示');
    expect(reasons.feedbacks!.single.id, 7);
    expect(reasons.feedbacks!.single.toast, isNull);
  });
}
