import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../../theme/app_theme.dart';
import '../../widgets/glass.dart';
import '../../widgets/transfer_list.dart';

/// 传输中心 — uploads and downloads in one place. iOS 27 style: scroll-under
/// glass navigation bar, collapsing large title, frosted grouped card and a
/// 44pt help button. The queues themselves are [TransferList].
class TransferScreen extends StatefulWidget {
  const TransferScreen({super.key});

  @override
  State<TransferScreen> createState() => _TransferScreenState();
}

class _TransferScreenState extends State<TransferScreen> {
  final _titleController = GlassLargeTitleController();

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  void _showHelp(BuildContext context) {
    final t = GlassTokens.of(context);
    showGlassSheet<void>(
      context,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Text(
          '上传与下载任务在这里排队。失败的任务可点 ↻ 重试，已结束的可 ✕ 移除。',
          style: TextStyle(fontSize: 13, color: t.muted, height: 1.5),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = GlassTokens.of(context);
    final pad = MediaQuery.paddingOf(context);
    return Stack(
      children: [
        Positioned.fill(
          child: CustomScrollView(
            controller: _titleController.scrollController,
            slivers: [
              SliverToBoxAdapter(child: SizedBox(height: pad.top + 44)),
              GlassLargeTitle(
                text: '传输中心',
                controller: _titleController,
                color: t.ink,
                padding: const EdgeInsets.fromLTRB(18, 4, 18, 10),
              ),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(18 + pad.left, 0, 18 + pad.right, 110 + pad.bottom),
                sliver: SliverToBoxAdapter(
                  child: GlassContainer.card(
                    surfaceStyle: GlassSurfaceStyle.solid,
                    shape: const LiquidRoundedSuperellipse(borderRadius: 20),
                    padding: const EdgeInsets.all(14),
                    child: TransferList(
                      showHeader: false,
                      onEmptyAction: () => context.go('/home'),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: GlassIsolationScope(
            isolated: true,
            defaultQuality: GlassQuality.premium,
            child: GlassAppBar(
              title: Text(
                '传输中心',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: t.ink),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              actions: [
                GlassCircleButton('info', size: 40, onTap: () => _showHelp(context)),
              ],
              padding: const EdgeInsets.symmetric(horizontal: 10),
              largeTitleController: _titleController,
            ),
          ),
        ),
      ],
    );
  }
}
