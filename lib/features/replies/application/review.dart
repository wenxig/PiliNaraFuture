import 'dart:async';
import 'dart:math' as math;

import 'package:pilinarafuture/features/replies/application/prediction_queue.dart';
import 'package:pilinarafuture/features/replies/domain/review_policy.dart';
import 'package:pilinarafuture/features/replies/domain/rules.dart';
import 'package:pilinarafuture/features/replies/domain/text_input.dart';

/// One immutable model snapshot. Capture it before queuing a comment so that a
/// later download or removal cannot change which model the review records.
final class ReviewModels {
  ReviewModels({
    required this.versions,
    required this.supported,
    required this.fast,
    required this.image,
  });

  final Map<ReviewStage, String> versions;
  final bool supported;
  bool installed(ReviewStage stage) => versions.containsKey(stage);
  String? get version =>
      versions[ReviewStage.text] ?? versions.values.firstOrNull;
  late final Map<String, String> labels = Map.unmodifiable({
    for (final entry in versions.entries) entry.key.name: entry.value,
  });
  final Future<Decisions> Function(
    Visibility visible, {
    String? text,
    String? username,
    String? sender,
  })
  fast;
  final Future<Json> Function(ReplySample sample, Visibility visible) image;
}

double textConfidence(double score, double modelThreshold) {
  final margin = score - modelThreshold;
  if (margin >= 0) return 100 / (1 + math.exp(-margin));
  final odds = math.exp(margin);
  return 100 * odds / (1 + odds);
}

/// Single-use evaluation. No access to preferences, storage, notifiers, or FFI.
/// Progress is a snapshot, never the mutable collection of remaining stages.
final class ReviewRun {
  ReviewRun({
    required this.sample,
    required this.policy,
    required this.models,
    required this.visible,
    required this.active,
    required this.progress,
    this.manual = false,
  });

  final ReplySample sample;
  final ReviewPolicy policy;
  final ReviewModels models;
  final Visibility visible;
  final bool Function() active;
  final void Function(Json snapshot) progress;
  final bool manual;
  final _decisions = <String, Json>{};
  double? _confidence;
  Future<void>? _text;
  late final _input = prepareAiReplyText(sample.text, sample.mentions);

  bool get _requested => models.supported && (policy.enabled || manual);
  bool get _enabled => _requested && policy.stages.any(models.installed);

  void _publish(ReviewStage stage, Json decision) {
    _decisions[stage.name] = decision;
    if (!active()) return;
    progress({'confidence': _confidence, 'decisions': Map.of(_decisions)});
  }

  void _publishText(Json result) {
    final score = result['score'];
    final threshold = result['threshold'];
    if (score is num &&
        threshold is num &&
        score.isFinite &&
        threshold.isFinite) {
      _confidence = textConfidence(score.toDouble(), threshold.toDouble());
      result['confidence'] = _confidence;
    }
    _publish(.text, result);
  }

  Future<void> _startText() => _text ??= _scoreText();
  Future<void> _scoreText() async {
    if (!models.installed(.text)) {
      _publish(.text, {'skipped': ReviewStage.text.missing});
      return;
    }
    final results = await models.fast(
      visible,
      text: _input,
      sender: sample.username,
    );
    _publishText(results[ReviewStage.text.name]!);
  }

  Future<bool> _username({bool includeText = false}) async {
    final username = sample.username;
    if (username.trim().isEmpty || !models.installed(.username)) {
      _publish(.username, {
        'skipped': username.trim().isEmpty
            ? '用户名为空'
            : ReviewStage.username.missing,
      });
      if (includeText) await _startText();
      return false;
    }
    final withText = includeText && models.installed(.text);
    final results = await models.fast(
      visible,
      username: username,
      text: withText ? _input : null,
      sender: withText ? username : null,
    );
    final name = results[ReviewStage.username.name]!;
    if (withText) {
      _decisions[ReviewStage.username.name] = name;
      _publishText(results[ReviewStage.text.name]!);
    } else {
      _publish(.username, name);
      if (includeText) await _startText();
    }
    return name['label'] == 'avatar_match';
  }

  Future<double?> _avatar() async {
    if (!models.installed(.image)) {
      _publish(.image, {
        'skipped': sample.avatar.trim().isEmpty
            ? '头像为空'
            : ReviewStage.image.missing,
      });
      return null;
    }
    final result = await models.image(sample, visible);
    final probability = result['present'];
    double? score;
    if (probability is num && probability.isFinite) {
      score = probability.clamp(0, 1).toDouble() * 100;
      result['confidence'] = score;
    }
    _publish(.image, result);
    return score;
  }

  // 时间基线只跳过自动推理，不覆盖常规屏蔽规则。
  ReplyRule? _resolve(ReplyRule? rule) {
    if (manual) return null;
    if (rule?.filtered == true) return rule;
    final baseline = _enabled ? policy.baseline : null;
    final time = sample.ctime;
    if (baseline != null && time != null && time > 0 && time < baseline) {
      return ReplyRule.baseline;
    }
    return policy.followRetention ? rule : null;
  }

  void _skipRemaining(String reason) {
    for (final stage in ReviewStage.values) {
      _decisions.putIfAbsent(stage.name, () => {'skipped': reason});
    }
  }

  Future<Json> evaluate(ReplyRule? match) async {
    final config = {
      ...policy.values,
      'modelVersion': models.version,
      'modelVersions': models.labels,
      'avatarInstalled': models.installed(.image),
    };
    final rule = _resolve(match);
    final result = <String, dynamic>{'config': config, 'decisions': _decisions};
    if (rule != null) {
      _skipRemaining(rule.reason);
      if (!rule.filtered &&
          rule != ReplyRule.baseline &&
          _enabled &&
          policy.stages.contains(ReviewStage.text) &&
          _input.trim().isNotEmpty) {
        await _startText();
      }
      return {
        ...result,
        'origin': 'rule',
        'reason': rule.reason,
        'filtered': rule.filtered,
        'retained': !rule.filtered,
        'confidence': _confidence,
      };
    }
    if (!_enabled) {
      if (_requested) {
        for (final stage in policy.stages) {
          _decisions[stage.name] = {'skipped': stage.missing};
        }
        _skipRemaining('规则未运行');
      } else {
        _skipRemaining(models.supported ? '过滤未启用' : '设备架构不支持');
      }
      return {...result, 'confidence': null, 'filtered': false};
    }
    final (filtered, reason) = await _score();
    if (_text != null) await _text;
    _skipRemaining('规则未运行');
    return {
      ...result,
      'origin': 'ai',
      'time': DateTime.now().toUtc().toIso8601String(),
      'confidence': _confidence,
      'reason': reason,
      'filtered': policy.enabled && filtered,
    };
  }

  Future<(bool, String)> _score() async {
    var reason = '规则未运行';
    if (_input.trim().isEmpty) {
      reason = '评论正文为空';
      _decisions[ReviewStage.text.name] = {'skipped': reason};
      return (false, reason);
    }
    if (!active()) return (false, '评论已离开');
    final senderFirst = policy.preset == ReviewPreset.senderFirst;
    if (senderFirst) {
      // The label always needs text, even when the sender is positive.
      final (nameMatched, score) = await (
        _username(includeText: true),
        _avatar(),
      ).wait;
      if (score != null && score > (nameMatched ? 50 : 70)) {
        return (true, '发送者模型判定匹配');
      }
    }
    for (final stage in policy.stages) {
      if (!active()) return (false, '评论已离开');
      if (senderFirst && stage != ReviewStage.text) continue;
      switch (stage) {
        case .text:
          if (!senderFirst) await _startText();
          final score = _confidence;
          if (score == null) continue;
          if (score > policy.high) {
            _skipRemaining('正文置信度已超过直接过滤阈值');
            return (true, '正文置信度超过过滤阈值');
          }
          reason = '正文置信度未超过过滤阈值';
          if (policy.preset == ReviewPreset.textFirst && score <= policy.low) {
            return (false, reason);
          }
        case .username:
          if (await _username()) return (true, '用户名模型判定匹配');
          if (models.installed(.username)) reason = '用户名模型未判定匹配';
        case .image:
          // Text may run in parallel but its threshold applies only at its
          // configured position, after a higher-priority sender decision.
          if (policy.stages.contains(ReviewStage.text)) unawaited(_startText());
          final score = await _avatar();
          if (score != null) {
            if (score > policy.image) return (true, '头像置信度超过过滤阈值');
            reason = '头像置信度未超过过滤阈值';
          }
      }
    }
    return (false, reason);
  }
}
