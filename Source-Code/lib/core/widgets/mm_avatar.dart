import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../constants/app_spacing.dart';
import '../theme/app_theme.dart';

/// Refined circular profile avatar with optional Champagne Gold ring.
class MmProfileAvatar extends StatelessWidget {
  const MmProfileAvatar({
    super.key,
    required this.name,
    this.imageProvider,
    this.size = 44,
    this.showGoldRing = false,
    this.badge,
  });

  final String name;
  final ImageProvider? imageProvider;
  final double size;
  final bool showGoldRing;
  final Widget? badge;

  String _initials(String raw) {
    final List<String> parts =
        raw.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'MM';
    if (parts.length == 1) return parts.first.characters.first.toUpperCase();
    return (parts.first.characters.first + parts.last.characters.first)
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = context.isDarkMode;

    Widget avatar = Container(
      width: size,
      height: size,
      padding: showGoldRing ? const EdgeInsets.all(2.2) : EdgeInsets.zero,
      decoration: showGoldRing
          ? const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.champagneGoldLight,
                  AppColors.champagneGold,
                  AppColors.champagneGoldDark,
                ],
              ),
            )
          : null,
      child: CircleAvatar(
        radius: size / 2,
        backgroundColor:
            isDark ? AppColors.aubergineMedium : AppColors.aubergine,
        backgroundImage: imageProvider,
        child: imageProvider == null
            ? Text(
                _initials(name),
                style: context.textTheme.titleSmall?.copyWith(
                  color: AppColors.warmStoneLight,
                  fontSize: size * 0.34,
                  letterSpacing: 0.4,
                ),
              )
            : null,
      ),
    );

    if (badge == null) return avatar;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        avatar,
        Positioned(right: -2, bottom: -2, child: badge!),
      ],
    );
  }
}

/// Compact notification count or indicator dot overlayed onto any child icon.
class MmNotificationBadge extends StatelessWidget {
  const MmNotificationBadge({
    super.key,
    required this.child,
    this.count = 0,
    this.showDotOnly = false,
  });

  final Widget child;
  final int count;
  final bool showDotOnly;

  @override
  Widget build(BuildContext context) {
    final bool visible = showDotOnly || count > 0;
    if (!visible) return child;

    final String label = count > 99 ? '99+' : count.toString();

    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        Positioned(
          right: showDotOnly ? 0 : -5,
          top: showDotOnly ? 0 : -4,
          child: Container(
            padding: showDotOnly
                ? EdgeInsets.zero
                : const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
            constraints: BoxConstraints(
              minWidth: showDotOnly ? 9 : 18,
              minHeight: showDotOnly ? 9 : 18,
            ),
            decoration: BoxDecoration(
              color: AppColors.champagneGold,
              borderRadius: AppRadius.borderPill,
              border: Border.all(
                color: context.theme.scaffoldBackgroundColor,
                width: 1.5,
              ),
            ),
            alignment: Alignment.center,
            child: showDotOnly
                ? null
                : Text(
                    label,
                    style: const TextStyle(
                      color: AppColors.aubergineDeep,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      height: 1,
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}
