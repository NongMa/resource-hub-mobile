import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:open_filex/open_filex.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../providers/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import 'glass.dart';
import 'sf_icon.dart';

/// The upload + download queue list, shared by the transfer screen and any
/// sheet that wants to surface it. Watches [AppState] itself.
class TransferList extends StatelessWidget {
  final bool showHeader;
  final VoidCallback? onEmptyAction;
  const TransferList({super.key, this.showHeader = true, this.onEmptyAction});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final t = GlassTokens.of(context);
    final uploads = state.uploads.reversed.toList();
    final downloads = state.downloads.reversed.toList();

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showHeader)
          Row(
            children: [
              const SfIcon('upload', size: 18, color: AppColors.accent),
              const SizedBox(width: 8),
              Expanded(
                child: Text('传输中心', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: t.ink)),
              ),
              if (uploads.isNotEmpty)
                GlassButton.custom(
                  onTap: state.clearFinishedUploads,
                  width: 92,
                  height: 30,
                  shape: const LiquidRoundedSuperellipse(borderRadius: 100),
                  surfaceStyle: GlassSurfaceStyle.solid,
                  child: Text(
                    '清空已结束',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: t.accentText),
                  ),
                ),
            ],
          ),
        if (uploads.isEmpty && downloads.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 26),
            child: Column(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppColors.accent.withValues(alpha: .12),
                    shape: BoxShape.circle,
                  ),
                  child: Center(child: SfIcon('upload', size: 26, color: AppColors.accent)),
                ),
                const SizedBox(height: 12),
                Text('还没有上传或下载任务', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: t.ink)),
                const SizedBox(height: 5),
                Text(
                  '从文件页上传，或下载文件后在这里查看进度',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: t.dim, height: 1.4),
                ),
                if (onEmptyAction != null) ...[
                  const SizedBox(height: 16),
                  GlassButton.custom(
                    onTap: onEmptyAction!,
                    width: 112,
                    height: 44,
                    shape: const LiquidRoundedSuperellipse(borderRadius: 100),
                    surfaceStyle: GlassSurfaceStyle.solid,
                    color: AppColors.accent,
                    child: const Text(
                      '去文件页',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white),
                    ),
                  ),
                ],
              ],
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (uploads.isNotEmpty) ...[
                  _QueueHeader(label: '上传任务', t: t, onClear: state.clearFinishedUploads),
                  ...uploads.map((u) => _TransferItem(state: state, item: u)),
                ],
                if (downloads.isNotEmpty) ...[
                  if (uploads.isNotEmpty) const SizedBox(height: 10),
                  _QueueHeader(label: '下载任务', t: t, onClear: state.clearFinishedDownloads),
                  ...downloads.map((d) => _TransferItem(state: state, item: d)),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

/// Small caption above each queue section, with its own "clear finished".
class _QueueHeader extends StatelessWidget {
  final String label;
  final GlassTokens t;
  final VoidCallback onClear;
  const _QueueHeader({required this.label, required this.t, required this.onClear});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 6, 4, 6),
      child: Row(
        children: [
          Text(label, style: TextStyle(fontSize: 13, color: t.muted, fontWeight: FontWeight.w600)),
          const Spacer(),
          GlassButton.custom(
            onTap: onClear,
            width: 92,
            height: 30,
            shape: const LiquidRoundedSuperellipse(borderRadius: 100),
            surfaceStyle: GlassSurfaceStyle.solid,
            child: Text(
              '清空已结束',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: t.accentText),
            ),
          ),
        ],
      ),
    );
  }
}

class _TransferItem extends StatelessWidget {
  final AppState state;
  final dynamic item;
  const _TransferItem({required this.state, required this.item});

  @override
  Widget build(BuildContext context) {
    final t = GlassTokens.of(context);
    final isUp = item is UploadItem;
    final status = item.status.toString();
    final done = status == 'done';
    final error = status == 'error';
    final paused = status == 'paused';
    final color = done
        ? AppColors.green
        : (error ? AppColors.red : (paused ? AppColors.orange : AppColors.accent));
    final label = switch (status) {
      'done' => '已完成',
      'error' => '失败',
      'paused' => '已暂停',
      'queued' => '排队中',
      _ => '${item.percent}%',
    };
    final size = item is UploadItem && item.size > 0 ? formatSize(item.size) : '';
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
        decoration: BoxDecoration(
          color: t.card,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                SfIcon(isUp ? 'upload' : 'download', size: 16, color: color),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.name, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: t.ink), maxLines: 1, overflow: TextOverflow.ellipsis),
                      if (size.isNotEmpty)
                        Text(size, style: TextStyle(fontSize: 11.5, color: t.muted)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(label, style: TextStyle(fontSize: 13, color: color, fontWeight: FontWeight.w600)),
                if (error)
                  Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: GlassIconAction(
                      'refresh',
                      size: 15,
                      onTap: () => isUp ? state.transfers.retryUpload(item.id) : state.transfers.retryDownload(item.id),
                    ),
                  ),
                if (done && !isUp && item.path != null)
                  GlassIconAction('eye', size: 15, onTap: () => OpenFilex.open(item.path as String)),
                if (done || error)
                  GlassIconAction(
                    'close',
                    size: 14,
                    onTap: () => isUp ? state.removeUpload(item.id) : state.removeDownload(item.id),
                  ),
              ],
            ),
            if ((error || paused) && (item.error ?? '').toString().isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6, left: 24),
                child: Text(
                  item.error.toString(),
                  style: TextStyle(fontSize: 12, color: error ? AppColors.red : AppColors.orange),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            const SizedBox(height: 8),
            GlassProgressIndicator.linear(
              value: error || paused ? null : item.percent / 100,
              height: 4,
              minWidth: 0,
              color: color,
              backgroundColor: AppColors.accent.withValues(alpha: .18),
            ),
          ],
        ),
      ),
    );
  }
}