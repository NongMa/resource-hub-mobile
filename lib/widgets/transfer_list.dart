import 'package:flutter/material.dart';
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
  const TransferList({super.key, this.showHeader = true});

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
                child: Text('上传中心', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: t.ink)),
              ),
              if (uploads.isNotEmpty)
                TextButton(
                  onPressed: state.clearFinishedUploads,
                  style: TextButton.styleFrom(visualDensity: VisualDensity.compact, padding: const EdgeInsets.symmetric(horizontal: 8)),
                  child: const Text('清空已结束', style: TextStyle(fontSize: 13)),
                ),
            ],
          ),
        if (uploads.isEmpty && downloads.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 40),
            child: Column(
              children: [
                SfIcon('upload', size: 40, color: t.dim),
                const SizedBox(height: 10),
                Text('还没有上传或下载任务', style: TextStyle(fontSize: 14, color: t.muted)),
                const SizedBox(height: 4),
                Text('从文件页上传，或下载文件后在这里查看进度', style: TextStyle(fontSize: 12, color: t.dim)),
              ],
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ...uploads.map((u) => _TransferItem(state: state, item: u)),
                if (downloads.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 14, 4, 6),
                    child: Row(
                      children: [
                        Text('下载任务', style: TextStyle(fontSize: 13, color: t.muted, fontWeight: FontWeight.w600)),
                        const Spacer(),
                        TextButton(
                          onPressed: state.clearFinishedDownloads,
                          style: TextButton.styleFrom(visualDensity: VisualDensity.compact, padding: const EdgeInsets.symmetric(horizontal: 8)),
                          child: const Text('清空已结束', style: TextStyle(fontSize: 13)),
                        ),
                      ],
                    ),
                  ),
                  ...downloads.map((d) => _TransferItem(state: state, item: d)),
                ],
              ],
            ),
          ),
      ],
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
            ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: LinearProgressIndicator(
                value: error || paused ? null : item.percent / 100,
                minHeight: 4,
                backgroundColor: AppColors.accent.withValues(alpha: .18),
                valueColor: AlwaysStoppedAnimation(color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}