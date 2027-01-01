import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/replies/application/review.dart';
import 'package:pilinarafuture/features/replies/domain/review_policy.dart';
import 'package:pilinarafuture/features/replies/domain/rules.dart';

const _row = ReplySample('2', '1', '3', '名字', 'face', '回复 @某人：原文', []);

final class _Session {
  final stages = <String>[];
  final messages = <String>[];
  final progress = <Json>[];
  final first = Completer<void>();
  bool active = true;
  bool sender = false;
  double logit = 0;
  double image = .5;
  Completer<void>? delay;

  Future<Json> check({
    ReviewPreset preset = ReviewPreset.senderFirst,
    bool manual = false,
    bool supported = true,
    List<ReviewStage> installed = ReviewStage.values,
    ReplyRule? rule,
    ReplySample sample = _row,
    Map<String, Object> values = const {},
  }) {
    final models = ReviewModels(
      versions: {for (final stage in installed) stage: 'test'},
      supported: supported,
      fast: (visible, {username, text, sender}) async {
        if (text != null) expect(sender, sample.username);
        stages.add(
          username == null
              ? 'text'
              : text == null
              ? 'username'
              : 'both',
        );
        if (text != null) messages.add(text);
        return {
          if (text != null) 'text': {'score': logit, 'threshold': 0},
          if (username != null)
            'username': {'label': this.sender ? 'avatar_match' : 'no'},
        };
      },
      image: (sample, visible) async {
        stages.add('image');
        if (delay != null) await delay!.future;
        return {'present': image};
      },
    );
    return ReviewRun(
      sample: sample,
      manual: manual,
      models: models,
      policy: ReviewPolicy.read(null).select(preset).change(values),
      visible: () => active ? true : null,
      active: () => active,
      progress: (value) {
        progress.add(value);
        if (!first.isCompleted) {
          first.complete();
        }
      },
    ).evaluate(rule);
  }
}

void main() {
  test(
    'missing models do not create AI verdicts or mask ordinary exclusions',
    () async {
      final s = _Session();
      final pass = await s.check(installed: []);
      expect(pass['filtered'], isFalse);
      expect(pass.containsKey('origin'), isFalse);
      expect(pass['decisions']['text']['skipped'], ReviewStage.text.missing);
      final textOnly = await s.check(preset: .textOnly, installed: [.username]);
      expect(textOnly.containsKey('origin'), isFalse);
      final blocked = await s.check(installed: [], rule: .blocked);
      expect(blocked['origin'], 'rule');
      expect(blocked['filtered'], isTrue);
      expect(s.stages, isEmpty);
    },
  );

  test(
    'a partial install dispatches only models selected and installed',
    () async {
      final text = _Session()..logit = 5;
      final result = await text.check(installed: [.text]);
      expect(result['filtered'], isTrue);
      expect(text.stages, ['text']);
      expect(result['config']['modelVersions'], {'text': 'test'});
      expect(
        result['decisions']['username']['skipped'],
        ReviewStage.username.missing,
      );
      final name = _Session()..sender = true;
      final reply = await name.check(
        preset: .aggressive,
        installed: [.username],
      );
      expect(reply['filtered'], isTrue);
      expect(name.stages, ['username']);
      final image = _Session()..image = .78;
      final avatar = await image.check(installed: [.image]);
      expect(avatar['filtered'], isTrue);
      expect(image.stages, ['image']);
    },
  );

  test(
    'sender-first uses strict 50/70 bounds and keeps the text result',
    () async {
      for (final (matched, score, filtered) in [
        (true, .5, false),
        (true, .501, true),
        (false, .7, false),
        (false, .701, true),
      ]) {
        final s = _Session()
          ..sender = matched
          ..image = score;
        final decision = await s.check();
        expect(s.stages, ['both', 'image']);
        expect(s.messages, ['原文']);
        expect(decision['confidence'], 50);
        expect(decision['filtered'], filtered);
        expect(decision['config']['modelVersion'], 'test');
        expect(decision['config']['avatarInstalled'], true);
      }
    },
  );

  test('text and name short circuits avoid unused model calls', () async {
    for (final high in [true, false]) {
      final s = _Session()..logit = high ? 5 : 0;
      final result = await s.check(preset: .textFirst);
      expect(result['filtered'], high);
      expect(s.stages, ['text']);
      expect(
        result['decisions'].keys,
        unorderedEquals(['text', 'username', 'image']),
      );
    }
    final s = _Session()..sender = true;
    final result = await s.check(preset: .aggressive);
    expect(result['filtered'], true);
    expect(result['confidence'], isNull);
    expect(s.stages, ['username']);
  });

  test(
    'starting text alongside an image does not reorder the custom decision',
    () async {
      final s = _Session()
        ..image = .8
        ..logit = 6
        ..delay = Completer();
      final pending = s.check(
        preset: .custom,
        values: {
          'customRules': ['image', 'username', 'text'],
        },
      );
      await s.first.future;
      expect(s.progress.single['confidence'], greaterThan(95));
      expect(s.stages, ['text', 'image']);
      s.delay!.complete();
      final result = await pending;
      expect(result['reason'], '头像置信度超过过滤阈值');
      expect(s.messages, hasLength(1));
      expect(s.progress.first['decisions'].keys, ['text']);
      expect(s.progress.last['decisions'].keys, ['text', 'image']);
    },
  );

  test('a detached owner stops publication and later stages', () async {
    final s = _Session()..delay = Completer();
    final pending = s.check(
      preset: .custom,
      values: {
        'customRules': ['image', 'username', 'text'],
      },
    );
    s.active = false;
    s.delay!.complete();
    await pending;
    expect(s.stages, ['text', 'image']);
    expect(s.progress, isEmpty);
  });

  test(
    'manual inspection may bypass rules with AI off but cannot hide a row',
    () async {
      final s = _Session()..logit = 8;
      final decision = await s.check(
        rule: .blocked,
        manual: true,
        values: {'enabled': false},
      );
      expect(decision['confidence'], greaterThan(99));
      expect(decision['origin'], 'ai');
      expect(decision['filtered'], false);
      s.stages.clear();
      final unsupported = await s.check(manual: true, supported: false);
      expect(unsupported['filtered'], false);
      expect(s.stages, isEmpty);
    },
  );

  test('time baseline protects only AI, never regular exclusions', () async {
    const old = ReplySample('2', '1', '3', '名字', 'face', '正文', [], ctime: 1);
    final s = _Session();
    for (final rule in [
      ReplyRule.blacklist,
      ReplyRule.goods,
      ReplyRule.keyword,
    ]) {
      final decision = await s.check(sample: old, rule: rule);
      expect(decision['filtered'], true);
      expect(decision['reason'], rule.reason);
    }
    final retained = await s.check(
      sample: old,
      rule: .owner,
      values: {'followRetention': false},
    );
    expect(retained['reason'], ReplyRule.baseline.reason);
    expect(retained['retained'], true);
    expect(s.stages, isEmpty);
  });
}
