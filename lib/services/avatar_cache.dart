import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../models/models.dart';

class AvatarCache {
  final ValueNotifier<int> version = ValueNotifier(0);
  Directory? _dir;

  Future<Directory> get dir async {
    if (_dir != null) return _dir!;
    final base = await getApplicationDocumentsDirectory();
    _dir = Directory('${base.path}/avatar-cache');
    if (!await _dir!.exists()) await _dir!.create(recursive: true);
    return _dir!;
  }

  String _fileName(String key) => key.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_');

  Future<File?> get(Profile p) async {
    if (p.image == null || p.image!.isEmpty) return null;
    final f = File('${(await dir).path}/${_fileName(p.image!)}.jpg');
    if (!await f.exists()) return null;
    return f;
  }

  Future<File> put(List<int> bytes, Profile p) async {
    final key = p.image ?? 'avatar';
    final f = File('${(await dir).path}/${_fileName(key)}.jpg');
    await f.writeAsBytes(bytes);
    version.value++;
    return f;
  }

  Future<void> clear() async {
    final d = await dir;
    for (final f in d.listSync()) {
      if (f is File) await f.delete();
    }
    version.value++;
  }

  Future<int> size() async {
    final d = await dir;
    int total = 0;
    for (final f in d.listSync()) {
      if (f is File) total += await f.length();
    }
    return total;
  }
}

final avatarCache = AvatarCache();
