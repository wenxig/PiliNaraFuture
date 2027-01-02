import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/replies/application/filter.dart';
import 'package:pilinarafuture/features/replies/domain/review_policy.dart';

import '../../test/support/review_models.dart';
import 'fixtures.dart';
import 'reviews.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'profile reviews with verified release weights and temporary storage',
    () async {
      final text = await releaseFixture(ReviewStage.text);
      await releaseFixture(ReviewStage.username);
      addTearDown(closeFixtureStorage);
      await openFixtureStorage(
        prepare: (sandbox) =>
            prepareReviewModels(sandbox, files: File(text.graph).parent),
      );
      await profileReviewBatches();
      expect(ReplyFilter.instance.textEnabled, isTrue);
    },
    skip: !ReplyFilter.supported,
  );
}
