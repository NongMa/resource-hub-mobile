
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../models/models.dart';

/// Session-cookie based HTTP client mirroring the desktop client.
class ApiClient {
  String base;
  late final Dio _dio;
  final Map<String, String> _cookies = {};
  final ValueNotifier<String> baseNotifier;

  ApiClient(this.base) : baseNotifier = ValueNotifier(base) {
    _dio = Dio(BaseOptions(
      baseUrl: base,
      // Slow mobile networks need more room than the old 15s/60s pair.
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 120),
      headers: const {'Accept': 'application/json'},
      validateStatus: (s) => s != null && s < 500,
    ));
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
        if (_cookies.isNotEmpty) {
          options.headers['Cookie'] = _cookies.entries
              .map((e) => '${e.key}=${e.value}')
              .join('; ');
        }
        handler.next(options);
      },
      onResponse: (response, handler) {
        final setCookies = response.headers['set-cookie'];
        if (setCookies != null) {
          for (final sc in setCookies) {
            _absorbCookies(sc);
          }
        }
        handler.next(response);
      },
    ));
  }

  void setBase(String newBase) {
    base = newBase;
    baseNotifier.value = newBase;
    _dio.options.baseUrl = newBase;
  }

  void restoreCookies(Map<String, String> cookies) => _cookies.addAll(cookies);
  Map<String, String> get cookies => Map.unmodifiable(_cookies);

  void _absorbCookies(String raw) {
    // Split on ", " only where a new cookie begins (name=value), so commas
    // inside Expires=Wed, 21 Oct ... are not mistaken for separators.
    final parts = raw.split(RegExp(r',(?=\s*[^\s;,=]+=)'));
    for (final part in parts) {
      final seg = part.split(';').first.trim();
      final i = seg.indexOf('=');
      if (i <= 0) continue;
      final k = seg.substring(0, i).trim();
      final v = seg.substring(i + 1).trim();
      if (k.isEmpty || v.isEmpty) continue;
      if (v.toLowerCase() == 'deleted' || v == '""' || v == '""') {
        _cookies.remove(k);
      } else {
        _cookies[k] = v;
      }
    }
  }

  void clearCookies() => _cookies.clear();

  Future<void> downloadFile(String url, String savePath,
          {void Function(int received, int total)? onProgress, CancelToken? cancelToken}) async =>
      await _dio.download(url, savePath,
          onReceiveProgress: onProgress, cancelToken: cancelToken);

  ApiException _error(Response r, [String? fallback]) {
    String msg = fallback ?? '请求失败 (${r.statusCode})';
    String? code;
    final data = r.data;
    if (data is Map) {
      msg = data['error']?.toString() ??
          data['message']?.toString() ??
          msg;
      code = data['code']?.toString();
    }
    return ApiException(msg, code: code, status: r.statusCode ?? 0);
  }

  Future<Map<String, dynamic>> _json(
    String path, {
    String method = 'GET',
    Object? data,
    Map<String, dynamic>? query,
  }) async {
    final r = await _dio.request<Map<String, dynamic>>(
      path,
      data: data,
      queryParameters: query,
      options: Options(method: method, responseType: ResponseType.json),
    );
    if (r.statusCode != null && r.statusCode! >= 400) throw _error(r);
    if (r.data is Map) return Map<String, dynamic>.from(r.data as Map);
    return {};
  }

  Future<dynamic> _raw(String path, {Map<String, dynamic>? query}) async {
    final r = await _dio.get<dynamic>(path, queryParameters: query);
    if (r.statusCode != null && r.statusCode! >= 400) throw _error(r);
    return r.data;
  }

  // ---------- auth ----------

  Future<bool> session() async {
    // A short probe timeout: an unreachable server must not hold the splash
    // for the full 15s connect timeout.
    try {
      final r = await _dio.get<Map<String, dynamic>>(
        '/api/auth/session',
        options: Options(
          responseType: ResponseType.json,
          validateStatus: (s) => s != null && s < 500,
          connectTimeout: const Duration(seconds: 6),
          sendTimeout: const Duration(seconds: 6),
          receiveTimeout: const Duration(seconds: 8),
        ),
      );
      if (r.statusCode != null && r.statusCode! >= 400) return false;
      final j = r.data;
      if (j == null) return false;
      final u = j['user'];
      return u is Map && (u['email']?.toString().isNotEmpty ?? false);
    } catch (_) {
      return false;
    }
  }

  /// Returns {id, svg}; callers must send the id back with the login request.
  Future<Map<String, String>> captcha() async {
    final j = await _json('/api/auth/captcha?t=${DateTime.now().millisecondsSinceEpoch}');
    return {
      'id': j['id']?.toString() ?? '',
      'svg': j['svg']?.toString() ?? '',
    };
  }

  Future<Map<String, dynamic>> sendEmailCode(String email, String purpose) =>
      _json('/api/auth/email-code',
          method: 'POST', data: {'email': email, 'purpose': purpose});

  Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
    required String inviteCode,
    required String emailCode,
  }) =>
      _json('/api/auth/register',
          method: 'POST',
          data: {
            'name': name,
            'email': email,
            'password': password,
            'inviteCode': inviteCode,
            'emailCode': emailCode,
          });

  Future<void> resetPassword(String email, String password, String emailCode) async {
    final j = await _json('/api/auth/reset-password',
        method: 'POST',
        data: {'email': email, 'password': password, 'emailCode': emailCode});
    if (j['ok'] != true) throw ApiException(j['error']?.toString() ?? '重置失败');
  }

  /// Login guard. Returns the full JSON body even on 400/401 so the caller
  /// can react to captchaRequired / code — unlike _json which throws on 4xx.
  Future<Map<String, dynamic>> loginGuard(String email, String password,
      {String captchaId = '', String captchaCode = ''}) async {
    final r = await _dio.post<dynamic>(
      '/api/auth/login',
      data: {
        'email': email,
        'password': password,
        'captchaId': captchaId,
        'captchaCode': captchaCode,
      },
      options: Options(
        responseType: ResponseType.json,
        validateStatus: (s) => s != null && s < 500,
      ),
    );
    if (r.data is Map) return Map<String, dynamic>.from(r.data as Map);
    return {};
  }

  /// Exchanges a one-time login ticket for a NextAuth session cookie.
  Future<bool> completeLogin({
    required String email,
    required String password,
    required String ticket,
  }) async {
    final csrf = await _json('/api/auth/csrf');
    final token = csrf['csrfToken']?.toString() ?? '';
    if (token.isEmpty) throw ApiException('无法获取 CSRF');
    // A plain Map<String,String> makes Dio encode as x-www-form-urlencoded.
    // FormData + this content type would send multipart bytes the server cannot parse.
    final r = await _dio.post<String>(
      '/api/auth/callback/credentials',
      data: <String, String>{
        'csrfToken': token,
        'email': email,
        'password': password,
        'loginTicket': ticket,
        'callbackUrl': base,
        'json': 'true',
      },
      options: Options(
        contentType: 'application/x-www-form-urlencoded',
        responseType: ResponseType.plain,
        followRedirects: false,
        validateStatus: (s) => s != null && s < 500,
      ),
    );
    final setCookies = r.headers['set-cookie'];
    if (setCookies != null) {
      for (final sc in setCookies) {
        _absorbCookies(sc);
      }
    }
    final ok = await session();
    return ok;
  }

  // ---------- files / folders ----------

  Future<Map<String, dynamic>> files({
    String folderId = '',
    String query = '',
    int page = 1,
    int pageSize = 30,
    bool ascending = false,
  }) async {
    final q = <String, dynamic>{
      'page': page,
      'pageSize': pageSize,
    };
    if (folderId.isNotEmpty) q['folderId'] = folderId;
    if (query.isNotEmpty) q['q'] = query;
    if (ascending) q['sort'] = 'asc';
    final j = await _json('/api/files', query: q);
    return j;
  }

  Future<List<DriveFolder>> folders({String parent = ''}) async {
    final data = await _raw('/api/folders', query: {'parentId': parent});
    if (data is! List) return [];
    return data
        .whereType<Map>()
        .map((e) => DriveFolder.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<void> createFolder(String name, {String parent = ''}) =>
      _json('/api/folders',
          method: 'POST', data: {'name': name, 'parentId': parent});

  Future<void> createFileRecord({
    required String name,
    required String key,
    required int size,
    required String mimeType,
    String folderId = '',
  }) =>
      _json('/api/files',
          method: 'POST',
          data: {
            'name': name,
            'key': key,
            'size': size,
            'mimeType': mimeType,
            'folderId': folderId,
          });

  Future<void> moveFile(String id, String folderId) =>
      _json('/api/files',
          method: 'PATCH', data: {'id': id, 'folderId': folderId});

  Future<void> deleteFile(String id) =>
      _json('/api/files', query: {'id': id}, method: 'DELETE');

  Future<String> share(String fileId, {int expiresIn = 0}) async {
    final j = await _json('/api/share',
        method: 'POST', data: {'fileId': fileId, 'expiresIn': expiresIn});
    return j['url']?.toString() ?? '';
  }

  Future<Map<String, dynamic>> uploadTicket(String fileName, String folderId) =>
      _json('/api/files/upload',
          method: 'POST', data: {'fileName': fileName, 'folderId': folderId});

  /// Uploads bytes directly to Qiniu with progress (0..1) — avatars only;
  /// file uploads stream from disk through [uploadFileToQiniu] instead.
  Future<void> uploadBytesToQiniu({
    required String uploadUrl,
    required String token,
    required String key,
    required String fileName,
    required List<int> bytes,
    ProgressCallback? onProgress,
  }) async {
    final fd = FormData();
    fd.files.add(MapEntry('file', MultipartFile.fromBytes(bytes, filename: fileName)));
    fd.fields.addAll([
      MapEntry('token', token),
      MapEntry('key', key),
    ]);
    await _postUpload(uploadUrl, fd, onProgress);
  }

  /// Streams a local file to Qiniu. Never holds the file in memory, so a
  /// multi-GB video uploads as cheaply as a screenshot.
  Future<void> uploadFileToQiniu({
    required String uploadUrl,
    required String token,
    required String key,
    required String filePath,
    required String fileName,
    ProgressCallback? onProgress,
  }) async {
    final fd = FormData();
    fd.files.add(MapEntry('file', await MultipartFile.fromFile(filePath, filename: fileName)));
    fd.fields.addAll([
      MapEntry('token', token),
      MapEntry('key', key),
    ]);
    await _postUpload(uploadUrl, fd, onProgress);
  }

  Future<void> _postUpload(String uploadUrl, FormData fd, ProgressCallback? onProgress) async {
    await _dio.post<dynamic>(
      uploadUrl,
      data: fd,
      onSendProgress: onProgress,
      options: Options(
        sendTimeout: const Duration(minutes: 30),
        receiveTimeout: const Duration(minutes: 10),
        validateStatus: (s) => s != null && s < 400,
      ),
    );
  }

  // ---------- profile ----------

  Future<Profile> profile() async =>
      Profile.fromJson(await _json('/api/user'));

  Future<Profile> updateProfile({String? name, String? image}) async {
    final body = <String, dynamic>{};
    if (name != null && name.trim().isNotEmpty) body['name'] = name;
    if (image != null) body['image'] = image;
    return Profile.fromJson(await _json('/api/user', method: 'PATCH', data: body));
  }

  Future<Map<String, dynamic>> avatarTicket(String ext) =>
      _json('/api/user/avatar', method: 'POST', data: {'ext': ext});

  /// Fetches the current user's avatar bytes with the session cookie.
  Future<List<int>> avatarBytes() async {
    final r = await _dio.get<List<int>>(
      '/api/user/avatar',
      options: Options(responseType: ResponseType.bytes, followRedirects: true),
    );
    if (r.statusCode != null && r.statusCode! >= 400) {
      throw ApiException('头像加载失败 (${r.statusCode})');
    }
    return r.data ?? <int>[];
  }

  Future<void> discardAvatar(String key) =>
      _json('/api/user/avatar', query: {'key': key}, method: 'DELETE');

  Future<void> changePassword(String oldPassword, String newPassword) async {
    final j = await _json('/api/user/password',
        method: 'POST',
        data: {'oldPassword': oldPassword, 'newPassword': newPassword});
    if (j['ok'] != true) throw ApiException(j['error']?.toString() ?? '修改失败');
  }
}
