import 'package:pilinarafuture/models/model_owner.dart';

class FolloweeVote extends Owner {
  String _name;
  @override
  String get name => _name;
  String _face;
  @override
  String get face => _face;
  List<int> votes;
  int ctime;

  FolloweeVote({
    required super.mid,
    required this._name,
    required this._face,
    required this.votes,
    required this.ctime,
  });

  factory FolloweeVote.fromJson(Map<String, dynamic> json) => FolloweeVote(
    mid: json['uid'] as int?,
    name: json['name'] as String,
    face: json['face'] as String,
    votes: List<int>.from(json['votes'] as Iterable<Object?>),
    ctime: json['ctime'] as int,
  );
}
