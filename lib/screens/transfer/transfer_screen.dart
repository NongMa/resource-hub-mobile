import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../widgets/glass.dart';
import '../../widgets/sf_icon.dart';
import '../../widgets/transfer_list.dart';

/// 上传中心 — iOS 27 style: large title, frosted grouped cards, generous
/// spacing and a 44pt help button. The queue itself is [TransferList].
class TransferScreen extends StatelessWidget {
  const TransferScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = GlassTokens.of(context);
    return Column(
      children: [
        // iOS 27 large-title header with a single 44pt tool button.
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 14, 6),
          child: Row(
            children: [
              const SizedBox(width: 38, height: 38, child: Center(child: SfIcon('upload', size: 22, color: AppColors.accent))),
              const SizedBox(width: 12),
              Text('上传中心', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: t.ink, height: 1.1, letterSpacing: -0.5)),
              const Spacer(),
              GlassCircleButton('info', size: 44, onTap: () => showGlassSheet<void>(
                context,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(
                    '上传与下载任务在这里排队。失败的任务可点 ↻ 重试，已结束的可 ✕ 移除。',
                    style: TextStyle(fontSize: 13, color: t.muted, height: 1.5),
                  ),
                ),
              )),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 110),
            children: [
              SoftCard(
                radius: 20,
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                child: TransferList(showHeader: false),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
