import 'package:flutter_test/flutter_test.dart';

import 'package:nongma_drive/models/models.dart';

void main() {
  test('DriveFile parses and detects image', () {
    final f = DriveFile.fromJson({
      'id': '1',
      'name': 'IMG_2657.jpeg',
      'key': 'users/u/1.jpg',
      'size': 92200,
      'mimeType': 'image/jpeg',
      'createdAt': '2026-11-26T10:00:00Z',
      'url': 'https://example.com/a',
      'thumbnailUrl': 'https://example.com/t',
    });
    expect(f.isImage, true);
    expect(f.size, 92200);
    expect(f.thumbnailUrl, isNotNull);
  });

  test('DriveFile excludes svg from images', () {
    final f = DriveFile(
      id: '2',
      name: 'icon.svg',
      key: 'k',
      size: 10,
      mimeType: 'image/svg+xml',
      createdAt: '',
      url: '',
    );
    expect(f.isImage, false);
  });

  test('ApiException carries code', () {
    final e = ApiException('错误', code: 'EMAIL_CODE_INVALID', status: 400);
    expect(e.code, 'EMAIL_CODE_INVALID');
    expect(e.status, 400);
  });
}
