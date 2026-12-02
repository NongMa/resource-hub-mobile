import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:open_filex/open_filex.dart';
import 'package:photo_view/photo_view.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../models/models.dart';
import '../../providers/app_state.dart';
import '../../services/cache_manager.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/glass.dart';
import '../../widgets/sf_icon.dart';

/// Full-screen image viewer with pinch-zoom (`previewUrl`), plus download /
/// share / open-with actions on a glass bar.
class ImagePreviewScreen extends StatelessWidget {
  final DriveFile file;
  const ImagePreviewScreen({super.key, required this.file});

  @override
  Widget build(BuildContext context) {
    final url = file.previewUrl ?? file.smallUrl ?? file.url;
    final inset = MediaQuery.paddingOf(context);
    return Theme(
      data: AppTheme.dark(),
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            Positioned.fill(
              child: PhotoView(
                imageProvider: CachedNetworkImageProvider(url, cacheManager: previewCache),
                backgroundDecoration: const BoxDecoration(color: Colors.black),
                minScale: PhotoViewComputedScale.contained * 0.8,
                maxScale: PhotoViewComputedScale.covered * 4,
                loadingBuilder: (_, _) => const Center(
                  child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.accent),
                ),
                errorBuilder: (_, _, _) => Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SfIcon('photo', size: 40, color: Colors.white38),
                      const SizedBox(height: 10),
                      const Text('图片加载失败', style: TextStyle(color: Colors.white54, fontSize: 14)),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              top: inset.top + 8,
              left: 14,
              right: 14,
              child: Row(
                children: [
                  GlassCircleButton('back', color: Colors.white, onTap: () => Navigator.of(context).maybePop()),
                  const Spacer(),
                  GlassCircleButton('share', color: Colors.white, onTap: () => _shareSheet(context, file)),
                  const SizedBox(width: 10),
                  GlassCircleButton('download', color: Colors.white, onTap: () {
                    final s = context.read<AppState>();
                    final n = s.transfers.enqueueDownloads([file]);
                    if (context.mounted) toast(context, '已加入 $n 个下载任务');
                  }),
                  const SizedBox(width: 10),
                  GlassCircleButton('more', color: Colors.white, onTap: () async {
                    final s = context.read<AppState>();
                    final path = await s.transfers.openWithSystem(file);
                    if (path != null && context.mounted) {
                      Navigator.of(context).maybePop();
                      final r = await OpenFilex.open(path);
                      if (r.type != ResultType.done && context.mounted) toast(context, '没有可打开此文件的应用');
                    }
                  }),
                ],
              ),
            ),
            Positioned(
              left: 14,
              right: 14,
              bottom: inset.bottom + 14,
              child: GlassPanel(
                radius: 18,
                blur: 12,
                tint: const Color(0x66000000),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        file.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      formatSize(file.size),
                      style: const TextStyle(fontSize: 12, color: Colors.white60),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 分享 / 复制链接 / 保存到相册 — the three things a phone user expects
  /// from an image viewer.
  void _shareSheet(BuildContext context, DriveFile file) {
    final t = GlassTokens.of(context);
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: GlassPanel(
            radius: 26,
            blur: 16,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(file.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: t.ink)),
                const SizedBox(height: 8),
                _ShareRow(icon: 'share', label: '分享链接', onTap: () async {
                  Navigator.of(ctx).pop();
                  try {
                    final url = await context.read<AppState>().api.share(file.id);
                    if (url.isEmpty) {
                      if (context.mounted) toast(context, '获取链接失败');
                      return;
                    }
                    await SharePlus.instance.share(ShareParams(text: url, title: file.name));
                  } catch (e) {
                    if (context.mounted) toast(context, e.toString().replaceAll('Exception: ', ''));
                  }
                }),
                _ShareRow(icon: 'link', label: '复制链接', onTap: () async {
                  Navigator.of(ctx).pop();
                  try {
                    final url = await context.read<AppState>().api.share(file.id);
                    if (url.isEmpty) {
                      if (context.mounted) toast(context, '获取链接失败');
                      return;
                    }
                    await Clipboard.setData(ClipboardData(text: url));
                    if (context.mounted) toast(context, '链接已复制');
                  } catch (e) {
                    if (context.mounted) toast(context, e.toString().replaceAll('Exception: ', ''));
                  }
                }),
                _ShareRow(icon: 'photo', label: '保存到相册', onTap: () async {
                  Navigator.of(ctx).pop();
                  toast(context, '正在保存到相册…');
                  try {
                    await context.read<AppState>().transfers.saveImageToAlbum(file);
                    if (context.mounted) toast(context, '已保存到相册');
                  } catch (e) {
                    if (context.mounted) toast(context, e.toString().replaceAll('Exception: ', ''));
                  }
                }),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ShareRow extends StatelessWidget {
  final String icon;
  final String label;
  final Future<void> Function() onTap;
  const _ShareRow({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final t = GlassTokens.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 14),
        child: Row(
          children: [
            SfIcon(icon, size: 20, color: t.ink),
            const SizedBox(width: 12),
            Expanded(child: Text(label, style: TextStyle(fontSize: 15, color: t.ink))),
          ],
        ),
      ),
    );
  }
}
