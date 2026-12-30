import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../../theme/app_theme.dart';
import '../../widgets/glass.dart';
import '../../widgets/transfer_list.dart';

/// 传输中心 — uploads and downloads in one place. iOS 27 style: large title,
/// frosted grouped card, generous spacing and a 44pt help button. The queues
/// themselves are [TransferList].
class TransferScreen extends StatelessWidget {
  const TransferScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = GlassTokens.of(context);
    return Column(
      children: [
        // iOS 27 large-title header with a single 44pt tool button.
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 14, 4),
          child: Row(
            children: [
              Text('传输中心', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: t.ink, height: 1.1, letterSpacing: -0.5)),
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
              GlassContainer.card(
                surfaceStyle: GlassSurfaceStyle.solid,
                shape: const LiquidRoundedSuperellipse(borderRadius: 20),
                padding: const EdgeInsets.all(14),
                child: TransferList(showHeader: false, onEmptyAction: () => context.go('/home')),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
