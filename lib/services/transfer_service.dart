import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:gal/gal.dart';

import '../models/models.dart';
import '../providers/app_state.dart';
import 'cache_manager.dart';

class _UpJob {
  final UploadItem item;
  _UpJob(this.item);
}

/// Upload + download queues with the concurrency limits from Settings
/// (`上传并发数` / `下载并发数`), the `仅 Wi-Fi` download gate, and the
/// "open in another app" helper.
class TransferService {
  final AppState state;
  TransferService(this.state) {
    _listenConnectivity();
  }

  final List<_UpJob> _upQueue = [];
  int _upRunning = 0;
  final List<DownloadItem> _dlQueue = [];
  int _dlRunning = 0;

  /// Set when the Wi-Fi-only rule refuses a download; the queue stays parked
  /// until connectivity allows it again (or the user turns the rule off).
  bool _dlBlocked = false;
  StreamSubscription<List<ConnectivityResult>>? _connSub;

  void _listenConnectivity() {
    try {
      _connSub = Connectivity().onConnectivityChanged.listen((results) {
        if (!_dlBlocked && _dlQueue.isEmpty) return;
        final allowed = results.any((r) =>
            r == ConnectivityResult.wifi || r == ConnectivityResult.ethernet);
        if (allowed) resumeDownloads();
      });
    } catch (_) {
      // Plugin unavailable (e.g. widget tests) — the gate falls back to
      // per-run checks only.
    }
  }

  Future<void> dispose() async {
    await _connSub?.cancel();
    _connSub = null;
  }

  // ---------------- upload ----------------

  /// Enqueues local files for upload; returns how many were queued.
  Future<int> enqueueUploads(List<String> paths, {String folderId = ''}) async {
    final stamp = DateTime.now().microsecondsSinceEpoch;
    var n = 0;
    for (final path in paths) {
      final name = path.split(Platform.pathSeparator).last;
      int size = 0;
      try {
        size = await File(path).length();
      } catch (_) {}
      final item = UploadItem(
        id: '$stamp-${n++}',
        name: name,
        path: path,
        size: size,
        folderId: folderId,
      );
      state.addUpload(item);
      _upQueue.add(_UpJob(item));
    }
    _pumpUploads();
    return n;
  }

  void _pumpUploads() {
    while (_upRunning < state.maxUploads && _upQueue.isNotEmpty) {
      final job = _upQueue.removeAt(0);
      _upRunning++;
      // ignore: discarded_futures
      _runUpload(job).whenComplete(() {
        _upRunning--;
        _pumpUploads();
      });
    }
  }

  Future<void> _runUpload(_UpJob job) async {
    final item = job.item;
    try {
      state.updateUpload(item.id, status: 'uploading', percent: 3);
      final ticket = await state.api.uploadTicket(item.name, item.folderId);
      final token = ticket['token']?.toString() ?? '';
      final key = ticket['key']?.toString() ?? '';
      final uploadUrl = ticket['uploadUrl']?.toString() ?? 'https://upload.qiniup.com';
      if (token.isEmpty || key.isEmpty) throw Exception('上传凭证无效');
      state.updateUpload(item.id, percent: 6);
      await state.api.uploadFileToQiniu(
        uploadUrl: uploadUrl,
        token: token,
        key: key,
        filePath: item.path,
        fileName: item.name,
        onProgress: (sent, total) {
          final p = total > 0 ? (sent / total * 88).round() : 0;
          state.updateUpload(item.id, percent: 6 + p);
        },
      );
      state.updateUpload(item.id, percent: 96);
      await state.api.createFileRecord(
        name: item.name,
        key: key,
        size: item.size,
        mimeType: _mimeOf(item.name),
        folderId: item.folderId,
      );
      state.updateUpload(item.id, status: 'done', percent: 100);
      // Refresh the list when the upload landed in the folder being viewed.
      if (state.currentFolder == item.folderId && state.query.isEmpty) {
        await state.loadFiles();
      }
    } catch (e) {
      state.updateUpload(item.id,
          status: 'error', error: e.toString().replaceAll('Exception: ', ''));
    }
  }

  /// Re-queues a failed upload from the upload center.
  void retryUpload(String id) {
    final item = _findUpload(id);
    if (item == null || item.status != 'error') return;
    state.updateUpload(id, status: 'queued', percent: 0);
    _upQueue.add(_UpJob(item));
    _pumpUploads();
  }

  UploadItem? _findUpload(String id) {
    for (final u in state.uploads) {
      if (u.id == id) return u;
    }
    return null;
  }

  DownloadItem? _findDownload(String id) {
    for (final d in state.downloads) {
      if (d.id == id) return d;
    }
    return null;
  }

  // ---------------- download ----------------

  /// Enqueues downloads; returns how many were queued.
  int enqueueDownloads(Iterable<DriveFile> files) {
    var n = 0;
    final stamp = DateTime.now().microsecondsSinceEpoch;
    for (final f in files) {
      final item = DownloadItem(
        id: '$stamp-${n++}-${f.id}',
        name: f.name,
        url: f.downloadUrl ?? f.url,
      );
      state.addDownload(item);
      _dlQueue.add(item);
    }
    _pumpDownloads();
    return n;
  }

  void _pumpDownloads() {
    if (_dlBlocked) return;
    while (_dlRunning < state.maxDownloads && _dlQueue.isNotEmpty) {
      final item = _dlQueue.removeAt(0);
      _dlRunning++;
      // ignore: discarded_futures
      _runDownload(item).whenComplete(() {
        _dlRunning--;
        _pumpDownloads();
      });
    }
  }

  Future<void> _runDownload(DownloadItem item) async {
    // The Wi-Fi-only rule is re-checked per task, not just when the user
    // enqueued — a queue can outlive the network it was created on.
    final block = await downloadBlock();
    if (block != null) {
      _dlBlocked = true;
      _dlQueue.insert(0, item);
      state.updateDownload(item.id, status: 'paused', error: block);
      return;
    }
    try {
      state.updateDownload(item.id, status: 'downloading');
      final dir = await appCache.downloadsDir();
      final dest = '${dir.path}/${await _uniqueName(dir, _safeName(item.name))}';
      await state.api.downloadFile(
        item.url,
        dest,
        onProgress: (received, total) {
          final p = total > 0 ? (received / total * 100).round() : 0;
          state.updateDownload(item.id, percent: p);
        },
      );
      state.updateDownload(item.id, status: 'done', percent: 100, path: dest);
    } catch (e) {
      state.updateDownload(item.id, status: 'error', error: e.toString().replaceAll('Exception: ', ''));
    }
  }

  /// Unparks the download queue — after the network came back, after the user
  /// turned the Wi-Fi-only rule off, or after a retry.
  void resumeDownloads() {
    _dlBlocked = false;
    for (final d in state.downloads.where((d) => d.status == 'paused')) {
      state.updateDownload(d.id, status: 'queued', error: '');
    }
    _pumpDownloads();
  }

  /// Re-queues a failed download from the upload center.
  void retryDownload(String id) {
    final item = _findDownload(id);
    if (item == null || item.status != 'error') return;
    state.updateDownload(id, status: 'queued', percent: 0, error: '');
    _dlQueue.add(item);
    _pumpDownloads();
  }

  /// `null` when a download may start, otherwise the reason it may not.
  Future<String?> downloadBlock() async {
    if (!state.wifiOnly) return null;
    try {
      final results = await Connectivity().checkConnectivity();
      if (results.isEmpty || results.contains(ConnectivityResult.none)) return '当前无网络连接';
      if (results.contains(ConnectivityResult.mobile)) {
        return '当前为移动网络，已按设置暂停下载（设置 › 自动下载网络）';
      }
    } catch (_) {
      // Plugin unavailable — do not block.
    }
    return null;
  }

  /// Opens a non-image file in the system viewer, downloading it to a
  /// temporary folder first when it is not there yet.
  Future<String?> openWithSystem(DriveFile f, {void Function(int)? onProgress, CancelToken? cancelToken}) async {
    final dir = await openDir();
    final dest = '${dir.path}/${_safeName(f.name)}';
    final existing = File(dest);
    if (!await existing.exists()) {
      onProgress?.call(0);
      try {
        await state.api.downloadFile(
          f.downloadUrl ?? f.url,
          dest,
          cancelToken: cancelToken,
          onProgress: (received, total) {
            if (total > 0) onProgress?.call((received / total * 100).round());
          },
        );
      } catch (_) {
        // Cancelled or failed — never leave a half-written file behind.
        try {
          if (await existing.exists()) await existing.delete();
        } catch (_) {}
        rethrow;
      }
    }
    return dest;
  }

  /// Downloads an image into the shared temp folder and copies it into the
  /// system photo library (相册), which is the mobile counterpart of the
  /// desktop "save to disk" flow.
  Future<void> saveImageToAlbum(DriveFile f) async {
    final dir = await openDir();
    final dest = '${dir.path}/${_safeName(f.name)}';
    if (!await File(dest).exists()) {
      await state.api.downloadFile(f.previewUrl ?? f.downloadUrl ?? f.url, dest);
    }
    if (!await Gal.hasAccess()) {
      final granted = await Gal.requestAccess();
      if (!granted) throw Exception('未获得相册权限，请在系统设置中允许访问照片');
    }
    await Gal.putImage(dest);
  }

  String _mimeOf(String name) {    final ext = name.split('.').last.toLowerCase();
    const map = {
      'png': 'image/png', 'jpg': 'image/jpeg', 'jpeg': 'image/jpeg',
      'gif': 'image/gif', 'webp': 'image/webp', 'pdf': 'application/pdf',
      'mp4': 'video/mp4', 'mov': 'video/quicktime', 'zip': 'application/zip',
      'txt': 'text/plain', 'json': 'application/json',
    };
    return map[ext] ?? 'application/octet-stream';
  }

  String _safeName(String name) => name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');

  /// Same-name policy from the design: `a.pdf`, `a-1.pdf`, `a-2.pdf` …
  Future<String> _uniqueName(Directory dir, String name) async {
    var candidate = name;
    var i = 1;
    final dot = name.lastIndexOf('.');
    final stem = dot > 0 ? name.substring(0, dot) : name;
    final ext = dot > 0 ? name.substring(dot) : '';
    while (await File('${dir.path}/$candidate').exists()) {
      candidate = '$stem-${i++}$ext';
    }
    return candidate;
  }
}