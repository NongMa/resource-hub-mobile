import 'package:flutter_test/flutter_test.dart';

import 'package:nongma_drive/services/update_service.dart';

AppRelease _release(String version, int build) => AppRelease(
      version: version,
      build: build,
      tag: 'v$version+$build',
      apkUrl: 'https://example.com/app-release.apk',
      notes: '',
    );

void main() {
  test('parses release tags', () {
    expect(UpdateService.parseTag('v0.1.1+2'), ('0.1.1', 2));
    expect(UpdateService.parseTag('0.2.0'), ('0.2.0', 0));
    expect(UpdateService.parseTag('V1.0.0+10'), ('1.0.0', 10));
  });

  test('compares versions and build numbers', () {
    bool newer(String v, int b, AppRelease r) =>
        UpdateService.isNewerThan(currentVersion: v, currentBuild: b, release: r);

    expect(newer('0.1.0', 1, _release('0.1.1', 0)), isTrue);
    expect(newer('0.1.1', 1, _release('0.1.1', 2)), isTrue);
    expect(newer('0.1.1', 2, _release('0.1.1', 2)), isFalse);
    expect(newer('0.2.0', 5, _release('0.1.9', 99)), isFalse);
    expect(newer('1.0.0', 1, _release('1.0.1', 1)), isTrue);
  });
}