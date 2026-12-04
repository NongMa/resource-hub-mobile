import 'package:dio/dio.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

/// One published release pulled from GitHub Releases.
class AppRelease {
  final String version; // e.g. 0.1.1
  final int build; // e.g. 2 (the +N part of the pubspec version)
  final String tag;
  final String apkUrl;
  final String notes;

  const AppRelease({
    required this.version,
    required this.build,
    required this.tag,
    required this.apkUrl,
    required this.notes,
  });

  String get label => build > 0 ? '$version ($build)' : version;
}

/// Checks GitHub Releases for a newer APK and downloads it. The releases are
/// published by the mobile repo's CI whenever the pubspec version changes.
class UpdateService {
  UpdateService._();
  static final UpdateService instance = UpdateService._();

  /// Must match the repository whose CI publishes the APKs.
  static const repo = 'NongMa/resource-hub-mobile';

  final Dio _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 20),
    receiveTimeout: const Duration(seconds: 30),
    headers: const {
      'Accept': 'application/vnd.github+json',
      'User-Agent': 'NongMa-Drive-Android',
    },
    validateStatus: (s) => s != null && s < 500,
  ));

  /// The latest published release with an APK asset, or null when none.
  Future<AppRelease?> latest() async {
    final r = await _dio.get<Map<String, dynamic>>(
      'https://api.github.com/repos/$repo/releases/latest',
    );
    if (r.statusCode == 404) return null;
    if (r.statusCode != 200 || r.data == null) {
      throw Exception('检查更新失败 (${r.statusCode})');
    }
    final data = r.data!;
    final tag = (data['tag_name'] as String? ?? '').trim();
    if (tag.isEmpty) return null;
    final parsed = parseTag(tag);
    final assets = data['assets'] as List? ?? const [];
    Map? apk;
    for (final a in assets.whereType<Map>()) {
      final name = (a['name'] as String? ?? '').toLowerCase();
      if (name.endsWith('.apk')) {
        apk = a;
        break;
      }
    }
    final url = apk?['browser_download_url']?.toString() ?? '';
    if (url.isEmpty) return null;
    return AppRelease(
      version: parsed.$1,
      build: parsed.$2,
      tag: tag,
      apkUrl: url,
      notes: (data['body'] as String? ?? '').trim(),
    );
  }

  /// Whether [release] is newer than the installed build.
  Future<bool> isNewer(AppRelease release) async {
    final info = await PackageInfo.fromPlatform();
    return isNewerThan(
      currentVersion: info.version,
      currentBuild: int.tryParse(info.buildNumber) ?? 0,
      release: release,
    );
  }

  /// Pure version comparison (exposed for tests): semver then build number.
  static bool isNewerThan({
    required String currentVersion,
    required int currentBuild,
    required AppRelease release,
  }) {
    final current = _versionParts(currentVersion);
    final incoming = _versionParts(release.version);
    for (var i = 0; i < 3; i++) {
      if (incoming[i] != current[i]) return incoming[i] > current[i];
    }
    return release.build > currentBuild;
  }

  /// Downloads the release APK to the cache dir and returns its path.
  Future<String> download(
    AppRelease release, {
    void Function(int received, int total)? onProgress,
    CancelToken? cancelToken,
  }) async {
    final dir = await getTemporaryDirectory();
    final path = '${dir.path}/nongma-drive-${release.version}-${release.build}.apk';
    await _dio.download(
      release.apkUrl,
      path,
      onReceiveProgress: onProgress,
      cancelToken: cancelToken,
      options: Options(
        receiveTimeout: const Duration(minutes: 10),
        followRedirects: true,
      ),
    );
    return path;
  }

  /// Parses a release tag like `v0.1.1+2` into `(0.1.1, 2)`.
  static (String, int) parseTag(String tag) {
    var v = tag.trim();
    if (v.startsWith('v') || v.startsWith('V')) v = v.substring(1);
    final plus = v.indexOf('+');
    if (plus >= 0) {
      final build = int.tryParse(v.substring(plus + 1)) ?? 0;
      return (v.substring(0, plus), build);
    }
    return (v, 0);
  }

  static List<int> _versionParts(String version) {
    final parts = version.split('.');
    return List<int>.generate(3, (i) {
      if (i >= parts.length) return 0;
      final n = int.tryParse(parts[i].replaceAll(RegExp(r'[^0-9]'), ''));
      return n ?? 0;
    });
  }
}