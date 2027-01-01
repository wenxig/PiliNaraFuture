import 'package:pilinarafuture/domain/json_fields.dart';

class Feedback {
  Feedback({
    this.title,
    this.subtitle,
    this.type,
    this.reasons,
  });

  final String? title;
  final String? subtitle;
  final String? type;
  final List<Reason>? reasons;

  factory Feedback.fromJson(Map<String, dynamic> json) {
    return Feedback(
      title: json['title'] as String?,
      subtitle: json['subtitle'] as String?,
      type: json['type'] as String?,
      reasons: json.objects('reasons', Reason.fromJson),
    );
  }
}

class Reason {
  Reason({
    this.id,
    this.name,
    this.idType,
    this.reasonId,
  });

  final int? id;
  final String? name;
  final String? idType;
  final int? reasonId;

  factory Reason.fromJson(Map<String, dynamic> json) {
    return Reason(
      id: json['id'] as int?,
      name: json['name'] as String?,
      idType: json['id_type'] as String?,
      reasonId: json['reason_id'] as int?,
    );
  }
}
