import 'dart:convert';

import 'package:al_matn_hub_flutter/features/updates/domain/update_logic.dart';
import 'package:flutter_test/flutter_test.dart';

String releaseJson({
  String tag = 'v1.2.0',
  List<Map<String, Object?>> assets = const [],
}) => jsonEncode({
  'tag_name': tag,
  'html_url':
      'https://github.com/mfurqanwork/al_matn_hub_flutter/releases/tag/$tag',
  'assets': assets,
});

const apkAsset = {
  'name': 'Al-Matn-Hub-1.2.0.APK',
  'browser_download_url': 'https://example.test/Al-Matn-Hub-1.2.0.apk',
  'size': 12345,
  'digest': 'sha256:abc123',
};

void main() {
  group('parseRelease', () {
    test('reads the version, the .apk asset and its checksum', () {
      final r = parseRelease(
        releaseJson(
          assets: [
            {'name': 'notes.txt', 'browser_download_url': 'x', 'size': 1},
            apkAsset,
          ],
        ),
      );
      expect(r.version, '1.2.0');
      expect(r.apkUrl, 'https://example.test/Al-Matn-Hub-1.2.0.apk');
      expect(r.apkSize, 12345);
      expect(r.sha256, 'abc123');
      expect(
        r.pageUrl,
        'https://github.com/mfurqanwork/al_matn_hub_flutter/releases/tag/v1.2.0',
      );
    });

    test('a release without an .apk has no download', () {
      final r = parseRelease(releaseJson());
      expect(r.apkUrl, isNull);
      expect(r.sha256, isNull);
    });

    test('an asset without a sha256 digest has no checksum', () {
      final r = parseRelease(
        releaseJson(assets: [Map.of(apkAsset)..remove('digest')]),
      );
      expect(r.apkUrl, isNotNull);
      expect(r.sha256, isNull);
    });
  });

  group('isNewer', () {
    test('compares numerically', () {
      expect(isNewer('1.10.0', '1.9.0'), isTrue);
      expect(isNewer('1.9.0', '1.10.0'), isFalse);
    });
    test('the same version is not newer', () {
      expect(isNewer('1.0.0', '1.0.0'), isFalse);
    });
    test('ignores a leading v', () {
      expect(isNewer('v1.0.1', '1.0.0'), isTrue);
    });
    test('a pre-release or malformed version is never offered', () {
      expect(isNewer('1.1.0-beta', '1.0.0'), isFalse);
      expect(isNewer('1.0', '1.0.0'), isFalse);
      expect(isNewer('', '1.0.0'), isFalse);
    });
  });

  test('versionCodeFor packs major, minor and patch', () {
    expect(versionCodeFor('1.0.0'), 10000);
    expect(versionCodeFor('1.2.3'), 10203);
    expect(versionCodeFor('v2.10.5'), 21005);
  });

  group('downloadLabel', () {
    test('shows the percentage and the megabytes', () {
      expect(
        downloadLabel(45, 156222524),
        'Downloading 45% · 67.0 of 149.0 MB',
      );
      expect(
        downloadLabel(100, 156222524),
        'Downloading 100% · 149.0 of 149.0 MB',
      );
    });

    test('shows only the percentage when the size is unknown', () {
      expect(downloadLabel(45, 0), 'Downloading 45%');
    });
  });
}
