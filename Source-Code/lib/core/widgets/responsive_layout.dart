import 'package:flutter/material.dart';
import '../constants/app_spacing.dart';

/// Viewport classification helpers for phones, tablets and Flutter Web.
enum MmScreenSize { compact, medium, expanded }

extension MmMediaQuery on BuildContext {
  double get screenWidth => MediaQuery.sizeOf(this).width;

  MmScreenSize get screenSize {
    final double w = screenWidth;
    if (w < AppSpacing.compactMax) return MmScreenSize.compact;
    if (w < AppSpacing.mediumMax) return MmScreenSize.medium;
    return MmScreenSize.expanded;
  }

  bool get isCompact => screenSize == MmScreenSize.compact;
  bool get isMedium => screenSize == MmScreenSize.medium;
  bool get isExpanded => screenSize == MmScreenSize.expanded;
}

/// Centers content with adaptive horizontal padding and a readable max width.
class MmResponsiveContainer extends StatelessWidget {
  const MmResponsiveContainer({
    super.key,
    required this.child,
    this.maxWidth = AppSpacing.maxContentWidth,
    this.padding,
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final EdgeInsetsGeometry resolvedPadding = padding ??
        (context.isCompact
            ? AppSpacing.pagePaddingCompact
            : AppSpacing.pagePaddingExpanded);

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(padding: resolvedPadding, child: child),
      ),
    );
  }
}
