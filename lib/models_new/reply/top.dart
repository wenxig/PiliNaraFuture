import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/reply/upper.dart';

class Top {
  dynamic admin;
  Upper? upper;
  dynamic vote;

  Top({this.admin, this.upper, this.vote});

  factory Top.fromJson(Map<String, dynamic> json) => Top(
    admin: json['admin'] as dynamic,
    upper: json.object('upper', Upper.fromJson),
    vote: json['vote'] as dynamic,
  );
}
