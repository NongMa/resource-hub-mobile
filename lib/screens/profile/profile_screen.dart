import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../providers/app_state.dart';
import '../../services/avatar_cache.dart';
import '../../theme/app_theme.dart';
import '../../widgets/glass.dart';
import '../../widgets/sf_icon.dart';

/// 个人资料 — the mock's "个人资料" screen: glass app bar (with the ⚙ entry
/// to Settings), avatar row with camera badge, nickname card and the
/// change-password card.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _name = TextEditingController();
  String? _error;
  bool _busy = false;
  int _avatarVersion = 0;
  Future<List<int>>? _remoteAvatar;
  bool _remoteSaved = false;

  @override
  void initState() {
    super.initState();
    final p = context.read<AppState>().profile;
    _name.text = p?.name ?? '';
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    final r = await FilePicker.platform.pickFiles(type: FileType.image, allowMultiple: false);
    if (r == null || r.files.isEmpty || r.files.first.path == null) return;
    final cropped = await ImageCropper().cropImage(
      sourcePath: r.files.first.path!,
      aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
      compressQuality: 90,
      maxWidth: 256,
      maxHeight: 256,
      uiSettings: [
        AndroidUiSettings(toolbarTitle: '裁剪头像', lockAspectRatio: true, cropStyle: CropStyle.circle),
        IOSUiSettings(title: '裁剪头像', aspectRatioLockEnabled: true, cropStyle: CropStyle.circle),
      ],
    );
    if (cropped == null || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final state = context.read<AppState>();
      final ext = cropped.path.split('.').last.toLowerCase();
      final ticket = await state.api.avatarTicket(ext);
      final bytes = await File(cropped.path).readAsBytes();
      await state.api.uploadBytesToQiniu(
        uploadUrl: ticket['uploadUrl']?.toString() ?? 'https://upload.qiniup.com',
        token: ticket['token']?.toString() ?? '',
        key: ticket['key']?.toString() ?? '',
        fileName: 'avatar.$ext',
        bytes: bytes,
      );
      final p = await state.api.updateProfile(image: ticket['key']?.toString());
      await avatarCache.put(bytes, p);
      await state.loadProfile();
      if (mounted) {
        setState(() {
          _avatarVersion++;
          _remoteAvatar = null;
          _remoteSaved = false;
        });
        toast(context, '头像已更新');
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _removeAvatar() async {
    final state = context.read<AppState>();
    final key = state.profile?.image;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (key != null && key.isNotEmpty) await state.api.discardAvatar(key);
      await state.api.updateProfile(image: '');
      await avatarCache.clear();
      await state.loadProfile();
      if (mounted) {
        setState(() {
          _avatarVersion++;
          _remoteAvatar = null;
          _remoteSaved = false;
        });
        toast(context, '头像已移除');
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveName() async {
    if (_name.text.trim().isEmpty) {
      setState(() => _error = '昵称不能为空');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final state = context.read<AppState>();
      await state.api.updateProfile(name: _name.text.trim());
      await state.loadProfile();
      if (mounted) toast(context, '资料已保存');
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final p = state.profile;
    final t = GlassTokens.of(context);
    return Column(
      children: [
        // iOS 27 large-title header — no cramped nav bar on the profile tab.
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 14, 4),
          child: Row(
            children: [
              Text('我的', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: t.ink, height: 1.1, letterSpacing: -0.5)),
              const Spacer(),
              GlassCircleButton('gear', size: 44, onTap: () => context.push('/settings')),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 110),
            children: [
              _hero(p, state, t),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(_error!, style: const TextStyle(fontSize: 13, color: AppColors.red)),
                ),
              const SizedBox(height: 18),
              _Section(title: '个人资料', children: [
                _Field(label: '昵称', controller: _name, icon: 'person', hint: '输入昵称'),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: _busy ? null : _saveName,
                  child: Text(_busy ? '保存中…' : '保存资料'),
                ),
              ]),
            ],
          ),
        ),
      ],
    );
  }

  /// iOS 27 profile hero — frosted glass card with a large avatar, name and
  /// email, plus the camera badge. Tapping the avatar replaces it.
  Widget _hero(Profile? p, AppState state, GlassTokens t) {
    final hasImage = p?.image != null && p!.image!.isNotEmpty;
    return SoftCard(
      radius: 24,
      padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
      child: Column(
        children: [
          GestureDetector(
            onTap: _busy ? null : _pickAvatar,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [t.avatarA, t.avatarB]),
                    border: Border.all(color: Colors.white.withValues(alpha: t.isDark ? .18 : .8), width: 2.5),
                    boxShadow: [BoxShadow(color: t.shadow, blurRadius: 18, offset: const Offset(0, 6))],
                  ),
                  child: ClipOval(child: _avatarImage(p, state)),
                ),
                Positioned(
                  right: -2,
                  bottom: -2,
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: AppColors.accent,
                      shape: BoxShape.circle,
                      border: Border.all(color: t.card, width: 2.5),
                    ),
                    child: const Center(child: SfIcon('camera', size: 14, color: Colors.white)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            p?.name?.isNotEmpty == true ? p!.name! : '用户',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: t.ink),
          ),
          const SizedBox(height: 3),
          Text(p?.email ?? '', style: TextStyle(fontSize: 13, color: t.muted), maxLines: 1, overflow: TextOverflow.ellipsis),
          if (hasImage)
            TextButton(
              onPressed: _busy ? null : _removeAvatar,
              child: const Text('移除头像', style: TextStyle(fontSize: 13)),
            ),
        ],
      ),
    );
  }

  Widget _avatarImage(Profile? p, AppState state) {
    if (p == null || p.image == null || p.image!.isEmpty) {
      return Center(child: _initial(p, state));
    }
    return ValueListenableBuilder<int>(
      valueListenable: avatarCache.version,
      builder: (_, version, _) => FutureBuilder<File?>(
        key: ValueKey('avatar-${p.image}-$_avatarVersion-$version'),
        future: avatarCache.get(p),
        builder: (context, snap) {
          if (snap.hasData && snap.data != null) {
            return Image.file(snap.data!, fit: BoxFit.cover, width: 74, height: 74, gaplessPlayback: true);
          }
          // One network fetch per avatar version — the future is cached in
          // State so rebuilds (typing in the nickname field) never refetch.
          return FutureBuilder<List<int>>(
            future: _remoteAvatar ??= state.api.avatarBytes(),
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.done && snap.hasData && snap.data!.isNotEmpty) {
                if (!_remoteSaved) {
                  _remoteSaved = true;
                  avatarCache.put(snap.data!, p);
                }
                return Image.memory(Uint8List.fromList(snap.data!), fit: BoxFit.cover, width: 74, height: 74, gaplessPlayback: true);
              }
              return Center(child: _initial(p, state));
            },
          );
        },
      ),
    );
  }

  Widget _initial(Profile? p, AppState state) {
    final email = p?.email ?? '';
    final initial = email.isNotEmpty ? email[0].toUpperCase() : 'R';
    return Text(initial, style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w700));
  }
}

/// iOS 27 grouped section — small-caps header + frosted card with rows.
class _Section extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _Section({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    final t = GlassTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 2, 4, 8),
          child: Text(
            title.toUpperCase(),
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: t.muted, letterSpacing: 0.6),
          ),
        ),
        SoftCard(
          radius: 20,
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
        ),
      ],
    );
  }
}

/// iOS 27 text field row — label above a 44pt input with a leading glyph.
class _Field extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String icon;
  final String hint;
  const _Field({required this.label, required this.controller, required this.icon, required this.hint});

  @override
  Widget build(BuildContext context) {
    final t = GlassTokens.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label, style: TextStyle(fontSize: 12, color: t.muted)),
          const SizedBox(height: 5),
          Container(
            height: 44,
            // 3pt bottom inset nudges the centred content up ~1.5pt — CJK
            // glyphs otherwise read a touch low inside the pill.
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 3),
            decoration: BoxDecoration(
              color: t.glass2.withValues(alpha: .5),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                SfIcon(icon, size: 16, color: t.muted),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: controller,
                    textAlignVertical: TextAlignVertical.center,
                    style: TextStyle(fontSize: 15, color: t.ink),
                    decoration: InputDecoration(
                      hintText: hint,
                      hintStyle: TextStyle(fontSize: 14, color: t.dim),
                      filled: false,
                      // Collapse the decorator so its intrinsic height equals
                      // the text height — the Row then centres text and glyph.
                      isCollapsed: true,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      border: InputBorder.none,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
