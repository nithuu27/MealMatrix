import 'package:flutter/material.dart';

/// Displays the official MealMatrix logo image without redrawing, cropping,
/// recolouring, stretching, or distorting it.
class MmOfficialLogo extends StatelessWidget {
  const MmOfficialLogo({
    super.key,
    this.width,
    this.height,
    this.padding = EdgeInsets.zero,
    this.semanticLabel = 'MealMatrix logo',
    this.assetPath = defaultAssetPath,
  });

  /// Exact verified official logo asset path declared in `pubspec.yaml`.
  static const String defaultAssetPath = 'assets/images/mealmatrix_logo.webp.png';

  final double? width;
  final double? height;
  final EdgeInsetsGeometry padding;
  final String semanticLabel;
  final String assetPath;

  @override
  Widget build(BuildContext context) {
    final double resolvedWidth = width ?? 88;
    final double resolvedHeight = height ?? resolvedWidth;

    return Padding(
      padding: padding,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: resolvedWidth,
          maxHeight: resolvedHeight,
        ),
        child: SizedBox(
          width: resolvedWidth,
          height: resolvedHeight,
          child: Image.asset(
            assetPath,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.high,
            semanticLabel: semanticLabel,
            gaplessPlayback: true,
            errorBuilder: (context, error, stackTrace) {
              // Fail gracefully without inventing or drawing a replacement logo.
              return Center(
                child: Icon(
                  Icons.image_not_supported_outlined,
                  size: (resolvedWidth < resolvedHeight
                          ? resolvedWidth
                          : resolvedHeight) *
                      0.4,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  semanticLabel: 'Logo unavailable',
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
