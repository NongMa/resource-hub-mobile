import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';

import '../../providers/app_state.dart';
import '../../services/cache_manager.dart';
import '../../services/update_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/app_background.dart';
import '../../widgets/glass.dart';
import '../../widgets/sf_icon.dart';

/// 设置 — iOS 27 style: large title, grouped frosted cards with 44pt rows,
/// section headers, and account/cache management.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _versionLabel = 'v0.1.0';
  bool _checkingUpdate = false;

  bool get _isAndroid => !kIsWeb && Platform.isAndroid;

  @override
  void initState() {
    super.initState();
    PackageInfo.fromPlatform().then((info) {
      if (!mounted) return;
      setState(() {
        // Version only — the pubspec build number is not surfaced.
        _versionLabel = 'v${info.version}';
      });
    }).catchError((_) {});
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final t = GlassTokens.of(context);
    return Scaffold(
      backgroundColor: t.bg0,
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              // iOS 27 large title with 44pt back and about buttons.
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 10, 14, 6),
                child: Row(
                  children: [
                    GlassCircleButton(
                      'back',
                      size: 44,
                      onTap: () {
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go('/profile');
                        }
                      },
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '设置',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: t.ink,
                        height: 1.1,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const Spacer(),
                    GlassCircleButton('info', size: 44, onTap: () => _showAbout(context)),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 110),
                  children: [
                    _Section(
                      title: '连接与传输',
                      children: [
                        _Row(
                          key_: '服务地址',
                          value: _shortUrl(state.baseUrl),
                          accent: true,
                          onTap: () => _editBase(context, state),
                        ),
                        _Row(
                          key_: '下载并发数',
                          value: '${state.maxDownloads}',
                          onTap: () =>
                              _pickNumber(context, state, isDownload: true),
                        ),
                        _Row(
                          key_: '上传并发数',
                          value: '${state.maxUploads}',
                          onTap: () =>
                              _pickNumber(context, state, isDownload: false),
                        ),
                        _Row(
                          key_: '自动下载网络',
                          value: state.wifiOnly ? '仅 Wi-Fi' : 'Wi-Fi + 蜂窝',
                          onTap: () => _pickNetwork(context, state),
                        ),
                      ],
                    ),
                    _Section(
                      title: '界面',
                      children: [
                        _Row(
                          key_: '外观',
                          value: _themeLabel(state.themeMode),
                          icon: _themeIcon(state.themeMode),
                          onTap: () => _pickTheme(context, state),
                        ),
                        _Row(
                          key_: '默认视图',
                          value: state.viewMode == 'grid' ? '网格' : '列表',
                          onTap: () => state.saveSettings(
                            viewMode: state.viewMode == 'grid'
                                ? 'list'
                                : 'grid',
                          ),
                        ),
                      ],
                    ),
                    const _CacheGroup(),
                    _Section(
                      title: '账号',
                      children: [
                        _Row(
                          key_: '修改密码',
                          chevron: true,
                          onTap: () => context.push('/password'),
                        ),
                        _Row(
                          key_: '退出登录',
                          danger: true,
                          onTap: () => _confirmLogout(context, state),
                        ),
                      ],
                    ),
                    _Section(
                      title: '关于',
                      children: [
                        if (_isAndroid)
                          _Row(
                            key_: '检查更新',
                            value: _checkingUpdate ? '检查中…' : null,
                            chevron: true,
                            onTap: _checkingUpdate ? null : _checkUpdate,
                          ),
                        _Row(
                          key_: '版本',
                          value: _versionLabel,
                          chevron: true,
                          onTap: () => _showAbout(context),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _shortUrl(String url) {
    var s = url;
    for (final p in ['https://', 'http://']) {
      if (s.startsWith(p)) {
        s = s.substring(p.length);
        break;
      }
    }
    if (s.endsWith('/')) s = s.substring(0, s.length - 1);
    return s.length > 28 ? '${s.substring(0, 26)}…' : s;
  }

  static String _themeLabel(String v) => switch (v) {
    'dark' => '深色',
    'light' => '浅色',
    _ => '跟随系统',
  };

  static String _themeIcon(String v) => switch (v) {
    'dark' => 'moon',
    'light' => 'sun',
    _ => 'moon',
  };

  Future<void> _editBase(BuildContext context, AppState state) async {
    final ctrl = TextEditingController(text: state.baseUrl);
    final saved = await showGlassSheet<bool>(
      context,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            '服务地址',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            '填写你自建部署的地址，保存后重新连接',
            style: TextStyle(
              fontSize: 13,
              color: GlassTokens.of(context).muted,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: ctrl,
            autofocus: true,
            keyboardType: TextInputType.url,
            autocorrect: false,
            decoration: const InputDecoration(
              hintText: 'https://your-app.example.com/',
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () =>
                Navigator.of(context, rootNavigator: true).pop(true),
            child: const Text('保存'),
          ),
        ],
      ),
    );
    if (saved != true || ctrl.text.trim().isEmpty || !context.mounted) return;
    await state.saveSettings(baseUrl: ctrl.text.trim());
    if (context.mounted) {
      toast(context, '服务地址已更新');
      if (state.loggedIn) state.refreshAll();
    }
  }

  Future<void> _pickNumber(
    BuildContext context,
    AppState state, {
    required bool isDownload,
  }) async {
    final current = isDownload ? state.maxDownloads : state.maxUploads;
    final v = await showGlassOptions<int>(
      context,
      title: isDownload ? '下载并发数' : '上传并发数',
      selected: current,
      options: [for (var i = 1; i <= 10; i++) GlassOption(i, '$i')],
    );
    if (v == null) return;
    if (isDownload) {
      await state.saveSettings(maxDownloads: v);
    } else {
      await state.saveSettings(maxUploads: v);
    }
  }

  Future<void> _pickNetwork(BuildContext context, AppState state) async {
    final v = await showGlassOptions<bool>(
      context,
      title: '自动下载网络',
      selected: state.wifiOnly,
      options: const [
        GlassOption(true, '仅 Wi-Fi'),
        GlassOption(false, 'Wi-Fi + 蜂窝'),
      ],
    );
    if (v != null) await state.saveSettings(wifiOnly: v);
    if (v == false) state.transfers.resumeDownloads();
  }

  Future<void> _pickTheme(BuildContext context, AppState state) async {
    final v = await showGlassOptions<String>(
      context,
      title: '外观',
      selected: state.themeMode,
      options: const [
        GlassOption('system', '跟随系统', icon: 'moon'),
        GlassOption('light', '浅色', icon: 'sun'),
        GlassOption('dark', '深色', icon: 'moon'),
      ],
    );
    if (v != null) await state.saveSettings(themeMode: v);
  }

  void _showAbout(BuildContext context) {
    final t = GlassTokens.of(context);
    showGlassSheet<void>(
      context,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SfIcon('gear', size: 30, color: AppColors.accent),
          const SizedBox(height: 8),
          const Text('NongMa Drive', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(_versionLabel, style: TextStyle(fontSize: 14, color: t.muted)),
          const SizedBox(height: 10),
          Text('iOS / Android / iPadOS · 液态玻璃', style: TextStyle(fontSize: 13, color: t.muted)),
        ],
      ),
    );
  }

  Future<void> _checkUpdate() async {
    if (_checkingUpdate) return;
    setState(() => _checkingUpdate = true);
    try {
      final latest = await UpdateService.instance.latest();
      if (!mounted) return;
      if (latest == null || !await UpdateService.instance.isNewer(latest)) {
        if (mounted) toast(context, '已是最新版本');
        return;
      }
      if (!mounted) return;
      final notes = _clip(latest.notes, 180);
      final ok = await confirmDialog(
        context,
        title: '发现新版本 ${latest.label}',
        message: notes.isEmpty ? '是否下载并安装？' : '$notes\n\n是否下载并安装？',
        confirmLabel: '下载并安装',
      );
      if (!ok || !mounted) return;
      await _downloadAndInstall(latest);
    } catch (e) {
      if (mounted) toast(context, e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _checkingUpdate = false);
    }
  }

  /// Downloads the APK with a cancelable progress dialog, then hands it to
  /// the system package installer.
  Future<void> _downloadAndInstall(AppRelease release) async {
    final progress = ValueNotifier<double?>(0);
    final token = CancelToken();
    var finished = false;

    final dialog = showDialog<void>(
      context: context,
      useRootNavigator: true,
      barrierDismissible: true,
      builder: (ctx) => AlertDialog(
        title: const Text('正在下载更新'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('v${release.label}', maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 12),
            ValueListenableBuilder<double?>(
              valueListenable: progress,
              builder: (_, v, _) => LinearProgressIndicator(
                value: v,
                minHeight: 4,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('取消')),
        ],
      ),
    );
    dialog.then((_) {
      if (finished) return;
      finished = true;
      token.cancel('用户取消');
    });

    try {
      final path = await UpdateService.instance.download(
        release,
        onProgress: (received, total) {
          progress.value = total > 0 ? received / total : null;
        },
        cancelToken: token,
      );
      if (!mounted || finished) return;
      finished = true;
      Navigator.of(context, rootNavigator: true).pop();
      final r = await OpenFilex.open(path);
      if (!mounted) return;
      if (r.type != ResultType.done) {
        toast(context, '无法打开安装器，请在系统设置中允许安装未知来源应用');
      }
    } on DioException catch (e) {
      if (CancelToken.isCancel(e) || !mounted) return;
      if (!finished) {
        finished = true;
        Navigator.of(context, rootNavigator: true).pop();
      }
      toast(context, e.toString().replaceAll('Exception: ', ''));
    } catch (e) {
      if (!mounted) return;
      if (!finished) {
        finished = true;
        Navigator.of(context, rootNavigator: true).pop();
      }
      toast(context, e.toString().replaceAll('Exception: ', ''));
    }
  }

  static String _clip(String text, int max) =>
      text.length <= max ? text : '${text.substring(0, max)}…';

  Future<void> _confirmLogout(BuildContext context, AppState state) async {
    final ok = await confirmDialog(
      context,
      title: '退出登录',
      message: '确定要退出当前账号吗？已下载的文件会保留。',
      confirmLabel: '退出',
      danger: true,
    );
    if (!ok || !context.mounted) return;
    await state.logout();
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
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: t.muted,
              letterSpacing: 0.6,
            ),
          ),
        ),
        SoftCard(
          radius: 20,
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
        const SizedBox(height: 18),
      ],
    );
  }
}

/// `.setrow` — label on the left, value (dim) or accent value on the right.
class _Row extends StatelessWidget {
  final String key_;
  final String? value;
  final bool accent;
  final bool chevron;
  final bool danger;
  final String? icon;
  final VoidCallback? onTap;
  const _Row({
    required this.key_,
    this.value,
    this.accent = false,
    this.chevron = false,
    this.danger = false,
    this.icon,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = GlassTokens.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 13),
        child: Row(
          children: [
            Expanded(
              child: Text(
                key_,
                style: TextStyle(
                  fontSize: 15,
                  color: danger ? AppColors.red : t.ink,
                ),
              ),
            ),
            if (value != null) ...[
              const SizedBox(width: 10),
              Text(
                value!,
                style: TextStyle(
                  fontSize: 14,
                  color: danger
                      ? AppColors.red
                      : (accent ? t.accentText : t.dim),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            if (icon != null) ...[
              const SizedBox(width: 6),
              SfIcon(icon!, size: 13, color: t.dim),
            ],
            if (chevron || (onTap != null && value == null && !danger)) ...[
              const SizedBox(width: 4),
              SfIcon('chevron', size: 12, color: t.accentText),
            ],
          ],
        ),
      ),
    );
  }
}

/// 缓存管理 — "清理" link + per-category size bars; downloads are separate.
class _CacheGroup extends StatefulWidget {
  const _CacheGroup();

  @override
  State<_CacheGroup> createState() => _CacheGroupState();
}

class _CacheGroupState extends State<_CacheGroup> {
  CacheStats? _stats;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _measure();
  }

  Future<void> _measure() async {
    final s = await appCache.stats();
    if (mounted) setState(() => _stats = s);
  }

  Future<void> _run(Future<void> Function() action, String done) async {
    setState(() => _busy = true);
    try {
      await action();
    } finally {
      await _measure();
      if (mounted) {
        setState(() => _busy = false);
        toast(context, done);
      }
    }
  }

  Future<void> _pickClear(BuildContext context) async {
    final v = await showGlassOptions<String>(
      context,
      title: '清理缓存',
      options: const [
        GlassOption('avatar', '头像缓存'),
        GlassOption('thumbs', '缩略图缓存'),
        GlassOption('previews', '预览缓存'),
        GlassOption('all', '清理全部缓存'),
      ],
    );
    if (v == null || !context.mounted) return;
    if (v == 'all') {
      final ok = await confirmDialog(
        context,
        title: '清理全部缓存',
        message: '将删除头像、缩略图和预览缓存，不影响已下载文件。',
        confirmLabel: '清理',
      );
      if (!ok || !context.mounted) return;
    }
    switch (v) {
      case 'avatar':
        await _run(appCache.clearAvatars, '头像缓存已清理');
      case 'thumbs':
        await _run(appCache.clearThumbnails, '缩略图缓存已清理');
      case 'previews':
        await _run(appCache.clearPreviews, '预览缓存已清理');
      case 'all':
        await _run(appCache.clearAllCaches, '缓存已清理');
    }
  }

  Future<void> _clearDownloads(BuildContext context) async {
    final ok = await confirmDialog(
      context,
      title: '清空下载文件',
      message: '这会删除所有已下载的文件，且不可恢复。',
      confirmLabel: '清空',
      danger: true,
    );
    if (!ok || !context.mounted) return;
    await _run(appCache.clearDownloads, '下载文件已清空');
  }

  @override
  Widget build(BuildContext context) {
    final t = GlassTokens.of(context);
    final s = _stats;
    final total = s == null ? 0 : (s.avatar + s.thumbs + s.previews);
    double pct(int v) => total <= 0 ? 0 : (v / total).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 2, 4, 8),
          child: Text(
            '缓存管理'.toUpperCase(),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: t.muted,
              letterSpacing: 0.6,
            ),
          ),
        ),
        SoftCard(
          radius: 20,
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 12),
          child: Column(
            children: [
              InkWell(
                onTap: _busy ? null : () => _pickClear(context),
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 13,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '清理缓存',
                          style: TextStyle(fontSize: 15, color: t.ink),
                        ),
                      ),
                      Text(
                        _busy ? '清理中…' : '清理',
                        style: TextStyle(fontSize: 14, color: t.accentText),
                      ),
                      const SizedBox(width: 4),
                      SfIcon('chevron', size: 12, color: t.accentText),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 2, 4, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Bar(
                      label: '头像',
                      size: s?.avatar,
                      ratio: pct(s?.avatar ?? 0),
                      color: t,
                    ),
                    _Bar(
                      label: '缩略图',
                      size: s?.thumbs,
                      ratio: pct(s?.thumbs ?? 0),
                      color: t,
                    ),
                    _Bar(
                      label: '预览',
                      size: s?.previews,
                      ratio: pct(s?.previews ?? 0),
                      color: t,
                    ),
                    InkWell(
                      onTap: _busy ? null : () => _clearDownloads(context),
                      borderRadius: BorderRadius.circular(6),
                      child: Padding(
                        padding: const EdgeInsets.only(top: 6, bottom: 2),
                        child: Text(
                          '已下载 ${s == null ? '…' : formatSize(s.downloads)}（独立清理）',
                          style: TextStyle(fontSize: 12, color: t.muted),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
      ],
    );
  }
}

class _Bar extends StatelessWidget {
  final String label;
  final int? size;
  final double ratio;
  final GlassTokens color;
  const _Bar({
    required this.label,
    required this.size,
    required this.ratio,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 5, bottom: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$label ${size == null ? '…' : formatSize(size!)}',
            style: TextStyle(fontSize: 12, color: color.muted),
          ),
          const SizedBox(height: 4),
          Container(
            height: 5,
            decoration: BoxDecoration(
              color: color.switchTrack,
              borderRadius: BorderRadius.circular(3),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: ratio,
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
