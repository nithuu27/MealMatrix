import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../constants/app_spacing.dart';

/// Displays the official MealMatrix logo asset without cropping, stretching,
/// recolouring, or distorting it when [logoAssetPath] is provided.
///
/// If no official image asset is bundled in the project yet, renders a
/// restrained Aubergine + Champagne Gold monogram placeholder so screens stay
/// visually consistent until the official logo file is placed in `assets/`.
class MmBrandMark extends StatelessWidget {
  const MmBrandMark({
    super.key,
    this.logoAssetPath,
    this.size = 76,
    this.showFrame = true,
  });

  final String? logoAssetPath;
  final double size;
  final bool showFrame;

  @override
  Widget build(BuildContext context) {
    final String? asset = logoAssetPath;
    if (asset != null && asset.isNotEmpty) {
      return SizedBox(
        width: size,
        height: size,
        child: Image.asset(
          asset,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.high,
          semanticLabel: 'MealMatrix official logo',
          errorBuilder: (context, error, stackTrace) => _buildPlaceholder(),
        ),
      );
    }
    return _buildPlaceholder();
  }

  Widget _buildPlaceholder() {
    if (!showFrame) {
      return SizedBox(
        width: size,
        height: size,
        child: Center(
          child: Text(
            'MM',
            style: TextStyle(
              fontSize: size * 0.36,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.4,
              color: AppColors.champagneGold,
            ),
          ),
        ),
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.aubergine,
        borderRadius: BorderRadius.circular(size * 0.26),
        border: Border.all(
          color: AppColors.champagneGold.withValues(alpha: 0.72),
          width: 1.5,
        ),
        boxShadow: AppShadows.subtleGoldGlow,
      ),
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.restaurant_menu_rounded,
            size: size * 0.36,
            color: AppColors.champagneGold,
          ),
          const SizedBox(height: 2),
          Text(
            'MM',
            style: TextStyle(
              fontSize: size * 0.16,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.6,
              color: AppColors.warmStoneLight,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}
