import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:path_provider/path_provider.dart';

import 'avatar_cache.dart';

/// Thumbnail cache — every `thumbnailUrl` image (imageView2/…/w/400/h/400).
final CacheManager thumbCache = CacheManager(
  Config('nm_thumbs', stalePeriod: const Duration(days: 30), maxNrOfCacheObjects: 600),
);

/// Preview cache — every `previewUrl` / `smallUrl` image.
final CacheManager previewCache = CacheManager(
  Config('nm_previews', stalePeriod: const Duration(days: 30), maxNrOfCacheObjects: 200),
);

class CacheStats {
  final int avatar;
  final int thumbs;
  final int previews;
  final int downloads;
  const CacheStats({this.avatar = 0, this.thumbs = 0, this.previews = 0, this.downloads = 0});

  int get caches => avatar + thumbs + previews;
  CacheStats copyWith({int? avatar, int? thumbs, int? previews, int? downloads}) => CacheStats(
        avatar: avatar ?? this.avatar,
        thumbs: thumbs ?? this.thumbs,
        previews: previews ?? this.previews,
        downloads: downloads ?? this.downloads,
      );
}

/// Cache + download-directory bookkeeping behind Settings › 缓存管理
/// (DESIGN.md §4). Bumps [version] after any clear so image widgets
/// re-fetch instead of showing deleted files.
class AppCache {
  final ValueNotifier<int> version = ValueNotifier(0);

  Future<Directory> _dir(Future<Directory> base, String name) async {
    final d = Directory('${(await base).path}/$name');
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  Future<Directory> thumbsDir() => _dir(getTemporaryDirectory(), 'nm_thumbs');
  Future<Directory> previewsDir() => _dir(getTemporaryDirectory(), 'nm_previews');
  Future<Directory> downloadsDir() => _dir(getApplicationDocumentsDirectory(), 'downloads');

  Future<int> sizeOf(Directory d) async {
    if (!await d.exists()) return 0;
    int total = 0;
    try {
      await for (final e in d.list(recursive: true, followLinks: false)) {
        if (e is File) {
          try {
            total += await e.length();
          } catch (_) {}
        }
      }
    } catch (_) {}
    return total;
  }

  Future<CacheStats> stats() async {
    final results = await Future.wait([
      avatarCache.size(),
      sizeOf(await thumbsDir()),
      sizeOf(await previewsDir()),
      sizeOf(await downloadsDir()),
    ]);
    return CacheStats(avatar: results[0], thumbs: results[1], previews: results[2], downloads: results[3]);
  }

  Future<void> clearAvatars() async {
    await avatarCache.clear();
    version.value++;
  }

  Future<void> clearThumbnails() async {
    await thumbCache.emptyCache();
    version.value++;
  }

  Future<void> clearPreviews() async {
    await previewCache.emptyCache();
    version.value++;
  }

  Future<void> clearAllCaches() async {
    await Future.wait([avatarCache.clear(), thumbCache.emptyCache(), previewCache.emptyCache()]);
    version.value++;
  }

  Future<void> clearDownloads() async {
    final d = await downloadsDir();
    await for (final e in d.list(followLinks: false)) {
      try {
        if (e is File) await e.delete();
      } catch (_) {}
    }
    version.value++;
  }
}

final appCache = AppCache();

/// Shared temporary folder for "open with another app" downloads.
Future<Directory> openDir() async {
  final base = await getTemporaryDirectory();
  final d = Directory('${base.path}/open');
  if (!await d.exists()) await d.create(recursive: true);
  return d;
}
