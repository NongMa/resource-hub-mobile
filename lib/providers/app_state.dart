import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api/api_client.dart';
import '../models/models.dart';
import '../services/transfer_service.dart';

const _prefsBaseUrl = 'base_url';
const _prefsMaxDownloads = 'max_downloads';
const _prefsMaxUploads = 'max_uploads';
const _prefsViewMode = 'view_mode';
const _prefsTheme = 'theme_mode';
const _prefsWifiOnly = 'wifi_only';
const _sessionKey = 'nongma_session';

class AppState extends ChangeNotifier {
  final storage = const FlutterSecureStorage();
  late SharedPreferences prefs;
  late ApiClient api;
  late final transfers = TransferService(this);

  bool _ready = false;
  bool get ready => _ready;

  static const defaultBaseUrl = 'https://your-app.example.com/';

  String _baseUrl = defaultBaseUrl;
  String get baseUrl => _baseUrl;

  /// Whether the user has pointed the app at their own deployment. The
  /// placeholder address cannot serve login / register / reset requests.
  bool get serverConfigured {
    final u = _baseUrl.trim();
    return u.isNotEmpty && u != defaultBaseUrl;
  }

  bool _loggedIn = false;
  bool get loggedIn => _loggedIn;

  Profile? _profile;
  Profile? get profile => _profile;

  String _currentFolder = '';
  String get currentFolder => _currentFolder;

  String _query = '';
  String get query => _query;

  String _viewMode = 'grid';
  String get viewMode => _viewMode;

  bool _ascending = false;
  bool get ascending => _ascending;

  final List<DriveFile> _files = [];
  List<DriveFile> get files => List.unmodifiable(_files);

  /// The folder whose contents [_files] currently belongs to. While a folder
  /// switch is in flight this differs from [currentFolder], which lets the UI
  /// show a skeleton immediately instead of stale rows from the old folder.
  String _filesFolder = '';
  String get filesFolder => _filesFolder;

  final List<DriveFolder> _folders = [];
  List<DriveFolder> get folders => List.unmodifiable(_folders);

  final List<DriveFolder> _allFolders = [];
  List<DriveFolder> get allFolders => List.unmodifiable(_allFolders);

  final List<DriveFolder> _crumbs = [];
  List<DriveFolder> get crumbs => List.unmodifiable(_crumbs);

  bool _loading = false;
  bool get loading => _loading;
  String? _error;
  String? get error => _error;

  final Set<String> _selected = {};
  Set<String> get selected => Set.unmodifiable(_selected);

  final List<UploadItem> _uploads = [];
  List<UploadItem> get uploads => List.unmodifiable(_uploads);

  final List<DownloadItem> _downloads = [];
  List<DownloadItem> get downloads => List.unmodifiable(_downloads);

  int _maxDownloads = 3;
  int get maxDownloads => _maxDownloads;
  int _maxUploads = 3;
  int get maxUploads => _maxUploads;

  String _themeMode = 'system';
  String get themeMode => _themeMode;
  bool _wifiOnly = false;
  bool get wifiOnly => _wifiOnly;

  Future<void> init() async {
    prefs = await SharedPreferences.getInstance();
    _baseUrl = prefs.getString(_prefsBaseUrl) ?? _baseUrl;
    _maxDownloads = prefs.getInt(_prefsMaxDownloads) ?? 3;
    _maxUploads = prefs.getInt(_prefsMaxUploads) ?? 3;
    _viewMode = prefs.getString(_prefsViewMode) ?? 'grid';
    _themeMode = prefs.getString(_prefsTheme) ?? 'system';
    _wifiOnly = prefs.getBool(_prefsWifiOnly) ?? false;
    api = ApiClient(_baseUrl);

    final saved = await storage.read(key: _sessionKey);
    if (saved != null && saved.isNotEmpty) {
      try {
        api.restoreCookies(Map<String, String>.from(
          (jsonDecode(saved) as Map).map((k, v) => MapEntry(k.toString(), v.toString())),
        ));
      } catch (_) {}
    }
    // A cleared server address means "not configured" — skip the session
    // probe so an empty base URL can never block the splash forever.
    if (serverConfigured) {
      _loggedIn = await api.session();
      if (_loggedIn) await refreshAll();
    }
    _ready = true;
    notifyListeners();
  }

  Future<void> saveSettings({
    String? baseUrl,
    int? maxDownloads,
    int? maxUploads,
    String? viewMode,
    String? themeMode,
    bool? wifiOnly,
  }) async {
    // Empty is meaningful here: it clears the address back to "unconfigured".
    if (baseUrl != null) {
      _baseUrl = baseUrl.trim();
      await prefs.setString(_prefsBaseUrl, _baseUrl);
      api.setBase(_baseUrl);
    }
    if (maxDownloads != null) {
      _maxDownloads = maxDownloads.clamp(1, 10);
      await prefs.setInt(_prefsMaxDownloads, _maxDownloads);
    }
    if (maxUploads != null) {
      _maxUploads = maxUploads.clamp(1, 10);
      await prefs.setInt(_prefsMaxUploads, _maxUploads);
    }
    if (viewMode != null) {
      _viewMode = viewMode;
      await prefs.setString(_prefsViewMode, viewMode);
    }
    if (themeMode != null) {
      _themeMode = themeMode;
      await prefs.setString(_prefsTheme, themeMode);
    }
    if (wifiOnly != null) {
      _wifiOnly = wifiOnly;
      await prefs.setBool(_prefsWifiOnly, wifiOnly);
    }
    notifyListeners();
  }

  void markLoggedIn() {
    _loggedIn = true;
    notifyListeners();
  }

  Future<void> persistSession() async {
    await storage.write(key: _sessionKey, value: jsonEncode(api.cookies));
  }

  Future<void> logout() async {
    await storage.delete(key: _sessionKey);
    api.clearCookies();
    _loggedIn = false;
    _profile = null;
    _files.clear();
    _folders.clear();
    _allFolders.clear();
    _crumbs.clear();
    _selected.clear();
    _uploads.clear();
    _downloads.clear();
    _currentFolder = '';
    _query = '';
    notifyListeners();
  }

  Future<void> refreshAll() async {
    await Future.wait([loadFiles(), loadFolders(), loadProfile(), loadAllFolders()]);
  }

  int _page = 1;
  bool _hasMore = false;
  bool get hasMore => _hasMore;
  bool _loadingMore = false;
  int get totalCount => _total;
  int _total = 0;

  Future<void> loadFiles({bool append = false}) async {
    if (append) {
      await loadMore();
      return;
    }
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _page = 1;
      final j = await api.files(
        folderId: _currentFolder,
        query: _query,
        ascending: _ascending,
        page: 1,
      );
      final list = (j['files'] as List? ?? [])
          .whereType<Map>()
          .map((e) => DriveFile.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      _total = (j['total'] is num) ? (j['total'] as num).toInt() : list.length;
      _hasMore = j['hasMore'] == true;
      _files
        ..clear()
        ..addAll(list);
      _filesFolder = _currentFolder;
    } catch (e) {
      _error = e.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// Infinite scroll: fetch the next page and append it.
  Future<void> loadMore() async {
    if (_loadingMore || !_hasMore || _loading) return;
    _loadingMore = true;
    try {
      final next = _page + 1;
      final j = await api.files(
        folderId: _currentFolder,
        query: _query,
        ascending: _ascending,
        page: next,
      );
      final list = (j['files'] as List? ?? [])
          .whereType<Map>()
          .map((e) => DriveFile.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      final seen = _files.map((f) => f.id).toSet();
      _files.addAll(list.where((f) => !seen.contains(f.id)));
      _page = next;
      _hasMore = j['hasMore'] == true;
    } catch (_) {
      // keep the current page; the user can scroll again to retry
    } finally {
      _loadingMore = false;
      notifyListeners();
    }
  }

  Future<void> loadFolders() async {
    try {
      final list = await api.folders(parent: _currentFolder);
      _folders
        ..clear()
        ..addAll(list);
      notifyListeners();
    } catch (_) {}
  }

  Future<void> loadAllFolders() async {
    final result = <DriveFolder>[];
    Future<void> walk(String parent) async {
      try {
        final list = await api.folders(parent: parent);
        for (final f in list) {
          result.add(f);
          await walk(f.id);
        }
      } catch (_) {}
    }
    await walk('');
    _allFolders
      ..clear()
      ..addAll(result);
    notifyListeners();
  }

  Future<void> loadProfile() async {
    try {
      _profile = await api.profile();
      notifyListeners();
    } catch (_) {}
  }

  void setQuery(String q) => _query = q;
  void toggleAscending() => setAscending(!_ascending);

  void setAscending(bool value) {
    if (_ascending == value) return;
    _ascending = value;
    loadFiles();
  }

  Future<void> openFolder(String id, {String name = ''}) async {
    _currentFolder = id;
    _query = '';
    _selected.clear();
    if (id.isEmpty) {
      _crumbs.clear();
    } else {
      final existing = _crumbs.indexWhere((c) => c.id == id);
      if (existing >= 0) {
        _crumbs.removeRange(existing + 1, _crumbs.length);
      } else {
        _crumbs.add(DriveFolder(id: id, name: name, createdAt: ''));
      }
    }
    notifyListeners();
    await Future.wait([loadFiles(), loadFolders()]);
  }

  void toggleSelected(String id) {
    if (_selected.contains(id)) {
      _selected.remove(id);
    } else {
      _selected.add(id);
    }
    notifyListeners();
  }

  void selectAll() {
    if (_selected.length >= _files.length) {
      _selected.clear();
    } else {
      _selected.addAll(_files.map((f) => f.id));
    }
    notifyListeners();
  }

  void clearSelection() {
    _selected.clear();
    notifyListeners();
  }

  List<DriveFile> get selectedFiles =>
      _files.where((f) => _selected.contains(f.id)).toList();

  Future<void> deleteSelected() async {
    for (final f in selectedFiles) {
      try {
        await api.deleteFile(f.id);
      } catch (_) {}
    }
    clearSelection();
    await loadFiles();
  }

  Future<void> moveSelected(String target) async {
    for (final f in selectedFiles) {
      try {
        await api.moveFile(f.id, target);
      } catch (_) {}
    }
    clearSelection();
    await loadFiles();
  }

  void addUpload(UploadItem item) {
    _uploads.add(item);
    notifyListeners();
  }

  void updateUpload(String id, {int? percent, String? status, String? error}) {
    UploadItem? u;
    for (final item in _uploads) {
      if (item.id == id) {
        u = item;
        break;
      }
    }
    if (u == null) return;
    if (percent != null) u.percent = percent;
    if (status != null) u.status = status;
    if (error != null) u.error = error;
    notifyListeners();
  }

  void clearFinishedUploads() {
    _uploads.removeWhere((u) => u.status == 'done' || u.status == 'error');
    notifyListeners();
  }

  void removeUpload(String id) {
    _uploads.removeWhere((u) => u.id == id);
    notifyListeners();
  }

  int get activeUploads =>
      _uploads.where((u) => u.status == 'queued' || u.status == 'uploading').length;

  // ---- downloads ----

  void addDownload(DownloadItem item) {
    _downloads.add(item);
    notifyListeners();
  }

  void updateDownload(String id, {int? percent, String? status, String? error, String? path}) {
    for (final item in _downloads) {
      if (item.id != id) continue;
      if (percent != null) item.percent = percent;
      if (status != null) item.status = status;
      if (error != null) item.error = error;
      if (path != null) item.path = path;
    }
    notifyListeners();
  }

  void removeDownload(String id) {
    _downloads.removeWhere((d) => d.id == id);
    notifyListeners();
  }

  void clearFinishedDownloads() {
    _downloads.removeWhere((d) => d.status == 'done' || d.status == 'error');
    notifyListeners();
  }

  /// Go up one level from the current folder (to the parent, or root).
  Future<void> openParentFolder() async {
    if (_crumbs.isEmpty) return;
    if (_crumbs.length == 1) {
      await openFolder('');
    } else {
      final parent = _crumbs[_crumbs.length - 2];
      await openFolder(parent.id, name: parent.name);
    }
  }
}
