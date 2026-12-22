import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../../l10n/translations.dart';
import '../../app/theme.dart';

/// Skeleton loaders: grey shapes where the content will appear, with a light
/// sweeping across them. Used instead of spinners.
class Skeleton extends StatelessWidget {
  const Skeleton({super.key, required this.child});

  final Widget child; // made of SkeletonBox widgets

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: context.tr('Loading'),
      child: Shimmer.fromColors(
        baseColor: context.colors.surfaceContainerHigh,
        highlightColor: context.colors.onSurface.withValues(alpha: 0.2),
        enabled: !MediaQuery.disableAnimationsOf(context),
        child: child,
      ),
    );
  }
}

/// One grey block.
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({super.key, required this.height, this.width});

  final double height;
  final double? width; // null means as wide as possible

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: width ?? double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        // Shimmer replaces this colour; it only has to be opaque.
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }
}

/// A column of card-shaped blocks: the watchlist while it loads.
class ListSkeleton extends StatelessWidget {
  const ListSkeleton({super.key, this.rows = 5});

  final int rows;

  @override
  Widget build(BuildContext context) {
    return Skeleton(
      child: Column(
        children: [
          for (var i = 0; i < rows; i++) const SkeletonBox(height: 84),
        ],
      ),
    );
  }
}

/// A price, a few buttons and a chart: the detail screen while it loads.
class DetailSkeleton extends StatelessWidget {
  const DetailSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const SingleChildScrollView(
      padding: EdgeInsets.all(16),
      child: Skeleton(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SkeletonBox(height: 44, width: 200),
            SkeletonBox(height: 20, width: 120),
            SkeletonBox(height: 40, width: 160),
            SkeletonBox(height: 280),
          ],
        ),
      ),
    );
  }
}
