import 'package:pilinarafuture/utils/update.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Update logic', () {
    test('accepts the latest stable release and rejects API errors', () {
      const stable = {'tag_name': 'v1', 'prerelease': false};
      const error = {'message': 'error'};
      expect(Update.selectRelease(stable, includePreRelease: false), stable);
      expect(Update.selectRelease(error, includePreRelease: false), isNull);
    });

    test('filters drafts and respects prerelease preference', () {
      const draft = {'draft': true};
      const preview = {'prerelease': true};
      const stable = {'tag_name': 'v1', 'prerelease': false};
      const releases = [draft, preview, stable];
      expect(Update.selectRelease(releases, includePreRelease: false), stable);
      expect(Update.selectRelease(releases, includePreRelease: true), preview);
      expect(
        Update.selectRelease([stable, preview], includePreRelease: true),
        stable,
      );
      expect(Update.selectRelease([preview], includePreRelease: false), isNull);
      expect(Update.selectRelease([], includePreRelease: true), isNull);
    });

    test('parses manifest version info', () {
      final result = Update.parseReleaseManifest({
        'schema_version': 1,
        'version_name': '2.0.9',
        'version_code': 5461,
        'commit_hash': 'abc',
        'release_tag': 'v2.0.9+1-20260618',
      });

      expect(result?.versionCode, 5461);
      expect(result?.releaseTag, 'v2.0.9+1-20260618');
    });

    test('extracts version code from legacy asset names', () {
      final versionCode = Update.extractVersionCodeFromAssets([
        {'name': 'PiliNaraFuture_android_2.0.9-da5fd1055+5461_arm64-v8a.apk'},
      ]);

      expect(versionCode, 5461);
    });

    test('detects update only when remote version code is greater', () {
      expect(
        Update.shouldNotifyUpdate(
          localVersionCode: 5461,
          remoteVersionCode: 5462,
        ),
        isTrue,
      );
      expect(
        Update.shouldNotifyUpdate(
          localVersionCode: 5461,
          remoteVersionCode: 5461,
        ),
        isFalse,
      );
      expect(
        Update.shouldNotifyUpdate(
          localVersionCode: 5462,
          remoteVersionCode: 5461,
        ),
        isFalse,
      );
    });

    test('falls back to asset version code when manifest is unavailable', () {
      final release = {
        'tag_name': 'v2.0.9+1-20260618',
        'assets': [
          {'name': 'PiliNaraFuture_android_2.0.9-da5fd1055+5461_arm64-v8a.apk'},
        ],
      };

      final info = Update.resolveRemoteVersionInfo(
        release,
        manifest: null,
      );

      expect(info?.versionCode, 5461);
      expect(info?.releaseTag, 'v2.0.9+1-20260618');
    });

    test('prefers manifest version info over legacy asset names', () {
      final info = Update.resolveRemoteVersionInfo(
        {
          'tag_name': 'v2.0.9+1-20260618',
          'assets': [
            {
              'name':
                  'PiliNaraFuture_android_2.0.9-da5fd1055+5461_arm64-v8a.apk',
            },
          ],
        },
        manifest: {
          'schema_version': 1,
          'version_name': '2.0.9',
          'version_code': 5462,
          'commit_hash': 'abc',
          'release_tag': 'v2.0.9+1-20260619',
        },
      );

      expect(info?.versionCode, 5462);
      expect(info?.releaseTag, 'v2.0.9+1-20260619');
    });

    test('returns null when neither manifest nor assets provide a version', () {
      final info = Update.resolveRemoteVersionInfo(
        {
          'tag_name': 'v2.0.9+1-20260618',
          'assets': [
            {'name': 'PiliNaraFuture_windows_2.0.9_x64_portable.zip'},
          ],
        },
        manifest: null,
      );

      expect(info, isNull);
    });
  });
}
