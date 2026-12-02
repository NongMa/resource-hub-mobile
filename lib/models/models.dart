class DriveFile {
  final String id;
  final String name;
  final String key;
  final int size;
  final String mimeType;
  final String createdAt;
  final String url;
  final String? downloadUrl;
  final String? thumbnailUrl;
  final String? previewUrl;
  final String? smallUrl;

  DriveFile({
    required this.id,
    required this.name,
    required this.key,
    required this.size,
    required this.mimeType,
    required this.createdAt,
    required this.url,
    this.downloadUrl,
    this.thumbnailUrl,
    this.previewUrl,
    this.smallUrl,
  });

  factory DriveFile.fromJson(Map<String, dynamic> j) => DriveFile(
        id: j['id']?.toString() ?? '',
        name: j['name']?.toString() ?? '',
        key: j['key']?.toString() ?? '',
        size: (j['size'] is num) ? (j['size'] as num).toInt() : 0,
        mimeType: j['mimeType']?.toString() ?? '',
        createdAt: j['createdAt']?.toString() ?? '',
        url: j['url']?.toString() ?? '',
        downloadUrl: j['downloadUrl']?.toString(),
        thumbnailUrl: j['thumbnailUrl']?.toString(),
        previewUrl: j['previewUrl']?.toString(),
        smallUrl: j['smallUrl']?.toString(),
      );

  bool get isImage {
    final m = mimeType.toLowerCase();
    if (m.startsWith('image/') && !m.contains('svg')) return true;
    const exts = ['.png', '.jpg', '.jpeg', '.webp', '.gif', '.bmp'];
    return exts.any((e) => name.toLowerCase().endsWith(e));
  }
}

class DriveFolder {
  final String id;
  final String name;
  final String? parentId;
  final int fileCount;
  final String createdAt;

  DriveFolder({
    required this.id,
    required this.name,
    this.parentId,
    this.fileCount = 0,
    required this.createdAt,
  });

  factory DriveFolder.fromJson(Map<String, dynamic> j) => DriveFolder(
        id: j['id']?.toString() ?? '',
        name: j['name']?.toString() ?? '',
        parentId: j['parentId']?.toString(),
        fileCount: (j['fileCount'] is num) ? (j['fileCount'] as num).toInt() : 0,
        createdAt: j['createdAt']?.toString() ?? '',
      );
}

class Profile {
  final String id;
  final String? name;
  final String? email;
  final String? image;
  final String? updatedAt;

  Profile({required this.id, this.name, this.email, this.image, this.updatedAt});

  factory Profile.fromJson(Map<String, dynamic> j) => Profile(
        id: j['id']?.toString() ?? '',
        name: j['name']?.toString(),
        email: j['email']?.toString(),
        image: j['image']?.toString(),
        updatedAt: j['updatedAt']?.toString(),
      );
}

class UploadItem {
  final String id;
  final String name;
  final String path;
  final String folderId;
  int size;
  String status; // queued | uploading | done | error
  int percent;
  String? error;

  UploadItem({
    required this.id,
    required this.name,
    required this.path,
    required this.size,
    this.folderId = '',
    this.status = 'queued',
    this.percent = 0,
    this.error,
  });
}

class DownloadItem {
  final String id;
  final String name;
  final String url;
  String status; // queued | downloading | paused | done | error
  int percent;
  String? path;
  String? error;

  DownloadItem({
    required this.id,
    required this.name,
    required this.url,
    this.status = 'queued',
    this.percent = 0,
    this.path,
    this.error,
  });
}

class ApiException implements Exception {
  final String message;
  final String? code;
  final int status;
  ApiException(this.message, {this.code, this.status = 0});

  @override
  String toString() => message;
}
