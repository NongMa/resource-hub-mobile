import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Skeleton placeholder shown while the first page of files loads. Mirrors the
/// real grid / list geometry so the content does not jump when data arrives.
class FileListSkeleton extends StatefulWidget {
  final bool grid;
  final int columns;
  final double cardHeight;
  const FileListSkeleton({
    super.key,
    required this.grid,
    required this.columns,
    required this.cardHeight,
  });

  @override
  State<FileListSkeleton> createState() => _FileListSkeletonState();
}

class _FileListSkeletonState extends State<FileListSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _pulse = Tween<double>(begin: .45, end: .95)
        .animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = GlassTokens.of(context);
    final Widget body;
    // Shrink-wrapped so the skeleton can live inside a CustomScrollView
    // sliver alongside the page's large title and toolbar.
    if (widget.grid) {
      body = GridView.builder(
        physics: const NeverScrollableScrollPhysics(),
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 110),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: widget.columns,
          mainAxisExtent: widget.cardHeight,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
        ),
        itemCount: 6,
        itemBuilder: (_, _) => _SkeletonCard(t: t),
      );
    } else {
      body = ListView.builder(
        physics: const NeverScrollableScrollPhysics(),
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 110),
        itemCount: 7,
        itemBuilder: (_, _) => _SkeletonRow(t: t),
      );
    }
    return FadeTransition(opacity: _pulse, child: body);
  }
}

class _Bone extends StatelessWidget {
  final GlassTokens t;
  final double? width;
  final double height;
  final double radius;
  const _Bone({required this.t, this.width, required this.height, this.radius = 6});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: t.line.withValues(alpha: .5),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

class _SkeletonCard extends StatelessWidget {
  final GlassTokens t;
  const _SkeletonCard({required this.t});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: t.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: t.line.withValues(alpha: .45), width: .5),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(height: 92, color: t.line.withValues(alpha: .35)),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Bone(t: t, height: 12, radius: 4, width: 120),
                const SizedBox(height: 7),
                _Bone(t: t, height: 10, radius: 4, width: 56),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SkeletonRow extends StatelessWidget {
  final GlassTokens t;
  const _SkeletonRow({required this.t});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: t.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: t.line.withValues(alpha: .4), width: .5),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: t.line.withValues(alpha: .35),
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Bone(t: t, height: 12, radius: 4, width: 170),
                  const SizedBox(height: 7),
                  _Bone(t: t, height: 10, radius: 4, width: 80),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}