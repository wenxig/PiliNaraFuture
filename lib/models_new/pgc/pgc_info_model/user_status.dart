import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_info_model/user_progress.dart';

class UserStatus {
  UserProgress? progress;
  int? favored;

  UserStatus({
    this.progress,
    this.favored,
  });

  factory UserStatus.fromJson(Map<String, dynamic> json) => UserStatus(
    progress: json.object('progress', UserProgress.fromJson),
    favored: json['favored'] as int?,
  );
}
