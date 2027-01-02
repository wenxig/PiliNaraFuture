import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/people/presentation/medal.dart';
import 'package:pilinarafuture/features/people/presentation/report_member.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/space/space/card.dart';

void main() {
  testWidgets(
    'a member report returns one-based codes, optional detail and a cancellation result',
    (tester) async {
      late BuildContext host;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              host = context;
              return const Scaffold(body: Text('member'));
            },
          ),
        ),
      );
      Future<MemberReportReasons?> open() =>
          chooseMemberReport(host, name: 'Member', mid: 42);
      Future<void> tap(String key) async {
        final target = find.text(
          tr('common.widgets.dialog.report_member.$key'),
        );
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      final first = open();
      await tester.pumpAndSettle();
      await tap('reason_c81234e5');
      await tap('reason_6eb1debd');
      await tap('reasonv2_5a737b46');
      await tap('reasonv2_8cb6b21c');
      await tap('text_fac2a67a');
      expect(await first, (categories: '3,1', detail: 4));
      final next = open();
      await tester.pumpAndSettle();
      await tap('reason_235ad286');
      await tap('reasonv2_0dfe43de');
      await tap('reasonv2_0dfe43de');
      await tap('text_fac2a67a');
      expect(await next, (categories: '2', detail: null));
      final cancel = open();
      await tester.pumpAndSettle();
      await tap('reason_6eb1debd');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(await cancel, isNull);
    },
  );

  testWidgets(
    'profile medal coalesces taps, ignores old rows and copies only a revealed name',
    (tester) async {
      final old = SpaceCard.fromJson({'mid': '42'});
      final newer = SpaceCard.fromJson({'mid': '52'});
      final pending = <String, Completer<LoadingState<String?>>>{};
      final copies = <String>[];
      Future<void> pump(SpaceCard card) => tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ProfileMedal(
              profile: card,
              style: const TextStyle(fontSize: 14),
              strutStyle: const StrutStyle(),
              copy: copies.add,
              fetch: (id) {
                final result = Completer<LoadingState<String?>>();
                expect(pending.containsKey(id), isFalse);
                pending[id.toString()] = result;
                return result.future;
              },
            ),
          ),
        ),
      );
      final target = find.byType(ProfileMedal);
      await pump(old);
      await tester.tap(target);
      await tester.tap(target);
      await pump(newer);
      await tester.tap(target);
      pending['42']!.complete(const Success('old'));
      pending['52']!.complete(const Success('current'));
      await tester.pumpAndSettle();
      expect(old.medalName, isNull);
      expect(newer.medalName, 'current');
      expect(copies, isEmpty);
      await tester.tap(target);
      expect(copies, ['current']);
    },
  );
}
