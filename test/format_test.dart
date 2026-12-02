import 'package:flutter_test/flutter_test.dart';
import 'package:nongma_drive/models/models.dart';
import 'package:nongma_drive/utils/format.dart';

void main() {
  group('formatSize', () {
    test('bytes under 1 KiB stay in B', () {
      expect(formatSize(0), '0 B');
      expect(formatSize(512), '512 B');
      expect(formatSize(1023), '1023 B');
    });

    test('KiB / MiB / GiB boundaries', () {
      expect(formatSize(1024), '1.0 KB');
      expect(formatSize(1024 * 1024), '1.0 MB');
      expect(formatSize(1024 * 1024 * 1024), '1.00 GB');
    });

    test('rounds large KiB to whole units', () {
      expect(formatSize(20 * 1024), '20 KB');
    });
  });

  group('formatDate', () {
    test('today / yesterday', () {
      final now = DateTime.now();
      expect(formatDate(now.toIso8601String()), '今天');
      expect(formatDate(now.subtract(const Duration(days: 1)).toIso8601String()), '昨天');
    });

    test('falls back to MM-dd within the year', () {
      final d = DateTime(DateTime.now().year, 3, 5);
      expect(formatDate(d.toIso8601String()), '03-05');
    });

    test('uses full year for other years', () {
      final d = DateTime(DateTime.now().year - 1, 3, 5);
      expect(formatDate(d.toIso8601String()).contains('-'), true);
    });

    test('empty string for unparseable input', () {
      expect(formatDate(''), '');
      expect(formatDate('not-a-date'), '');
    });
  });

  group('DriveFile', () {
    test('isImage is true for raster image types', () {
      final f = DriveFile.fromJson(const {
        'id': '1', 'name': 'a.png', 'key': 'k', 'size': 10,
        'mimeType': 'image/png', 'createdAt': '',
        'url': 'u',
      });
      expect(f.isImage, true);
    });

    test('isImage is false for svg', () {
      final f = DriveFile.fromJson(const {
        'id': '1', 'name': 'a.svg', 'key': 'k', 'size': 10,
        'mimeType': 'image/svg+xml', 'createdAt': '', 'url': 'u',
      });
      expect(f.isImage, false);
    });

    test('parses missing fields gracefully', () {
      final f = DriveFile.fromJson(const {});
      expect(f.id, '');
      expect(f.size, 0);
      expect(f.downloadUrl, isNull);
    });
  });

  group('UploadItem', () {
    test('defaults to queued at 0 percent', () {
      final u = UploadItem(id: 'x', name: 'n', path: 'p', size: 100);
      expect(u.status, 'queued');
      expect(u.percent, 0);
      expect(u.folderId, '');
    });
  });
}