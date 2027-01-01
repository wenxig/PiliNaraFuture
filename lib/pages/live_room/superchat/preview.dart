import 'package:pilinarafuture/models_new/live/live_superchat/item.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/utils/bili_utils.dart';
import 'package:pilinarafuture/utils/utils.dart';

SuperChatItem previewSuperChat() {
  final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
  return SuperChatItem.fromJson(
    {
      "id": Utils.random.nextInt(2147483647),
      "uid": 0,
      "price": 66,
      "start_time": now,
      "end_time": now + 5,
      "message": Utils.generateRandomString(55),
      "user_info": {
        "face": "",
        'face_frame': BiliUtils.liveGuardPendant(Utils.random.nextInt(4)),
        "uname": "UNAME",
      },
      'token': '',
      'ts': now,
      'uinfo': {
        'medal': {
          "name": "Medal",
          "level": Utils.random.nextInt(40),
          "id": 123,
          "ruid": 456,
          "v2_medal_color_start": "#4C7DFF99",
          "v2_medal_color_text": "#FFFFFF",
        },
      },
    },
    Utils.random.nextInt(2147483647),
    showMedal: prefs.read(K.showMedal),
  );
}
