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
      // Mirrors the real list: one inset-grouped surface with hairline
      // separators, no per-row chrome.
      body = ListView.builder(
        physics: const NeverScrollableScrollPhysics(),
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 110),
        itemCount: 7,
        itemBuilder: (_, i) => _SkeletonRow(t: t, first: i == 0, last: i == 6),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: t.line.withValues(alpha: .35),
              borderRadius: BorderRadius.circular(20),
            ),
          ),
        ),
        const SizedBox(height: 8),
        _Bone(t: t, height: 12, radius: 4, width: 120),
        const SizedBox(height: 6),
        _Bone(t: t, height: 10, radius: 4, width: 56),
      ],
    );
  }
}

class _SkeletonRow extends StatelessWidget {
  final GlassTokens t;
  final bool first;
  final bool last;
  const _SkeletonRow({required this.t, this.first = false, this.last = false});

  @override
  Widget build(BuildContext context) {
    const r = Radius.circular(22);
    return ClipRRect(
      borderRadius: BorderRadius.vertical(
        top: first ? r : Radius.zero,
        bottom: last ? r : Radius.zero,
      ),
      child: ColoredBox(
        color: t.group,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: t.line.withValues(alpha: .5),
                      borderRadius: BorderRadius.circular(11),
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
            if (!last)
              Padding(
                padding: const EdgeInsets.only(left: 72),
                child: Container(height: 0.5, color: t.line),
              ),
          ],
        ),
      ),
    );
  }
}