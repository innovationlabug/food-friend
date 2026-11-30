import 'package:flutter/material.dart';

/// Motion helper that respects platform/user reduced-motion preferences via
/// [MediaQuery.disableAnimationsOf].
class AppMotion {
  const AppMotion._();

  static const Duration fast = Duration(milliseconds: 150);
  static const Duration normal = Duration(milliseconds: 220);

  /// Returns [Duration.zero] when animations are disabled in [MediaQuery].
  static Duration duration(
    BuildContext context, [
    Duration target = normal,
  ]) {
    return MediaQuery.disableAnimationsOf(context) ? Duration.zero : target;
  }
}

/// Centralized design tokens for spacing, corner radii, and WCAG-verified
/// semantic surface/foreground colors across light and dark themes.
@immutable
class AppDesignTokens extends ThemeExtension<AppDesignTokens> {
  const AppDesignTokens({
    required this.spaceXs,
    required this.spaceSm,
    required this.spaceMd,
    required this.spaceLg,
    required this.spaceXl,
    required this.spaceXxl,
    required this.radiusSm,
    required this.radiusMd,
    required this.radiusLg,
    required this.radiusSheet,
    required this.success,
    required this.successContainer,
    required this.onSuccessContainer,
    required this.warning,
    required this.warningContainer,
    required this.onWarningContainer,
    required this.neutralBadge,
    required this.neutralBadgeContainer,
    required this.favorite,
    required this.liked,
    required this.disliked,
    required this.subtleCardSurface,
    required this.subtleCardBorder,
  });

  final double spaceXs;
  final double spaceSm;
  final double spaceMd;
  final double spaceLg;
  final double spaceXl;
  final double spaceXxl;

  final double radiusSm;
  final double radiusMd;
  final double radiusLg;
  final double radiusSheet;

  final Color success;
  final Color successContainer;
  final Color onSuccessContainer;

  final Color warning;
  final Color warningContainer;
  final Color onWarningContainer;

  final Color neutralBadge;
  final Color neutralBadgeContainer;

  final Color favorite;
  final Color liked;
  final Color disliked;

  final Color subtleCardSurface;
  final Color subtleCardBorder;

  /// Builds brightness-aware tokens from a Material 3 [ColorScheme], ensuring
  /// text and icon pairs meet WCAG AA contrast in both light and dark modes.
  factory AppDesignTokens.fromColorScheme(ColorScheme colorScheme) {
    final isDark = colorScheme.brightness == Brightness.dark;
    return AppDesignTokens(
      spaceXs: 4.0,
      spaceSm: 8.0,
      spaceMd: 12.0,
      spaceLg: 16.0,
      spaceXl: 24.0,
      spaceXxl: 32.0,
      radiusSm: 8.0,
      radiusMd: 12.0,
      radiusLg: 16.0,
      radiusSheet: 20.0,
      success: isDark ? const Color(0xFF81C784) : const Color(0xFF1B6B46),
      successContainer: colorScheme.primaryContainer.withValues(alpha: 0.4),
      onSuccessContainer: colorScheme.onPrimaryContainer,
      warning: isDark ? const Color(0xFFFFD54F) : const Color(0xFF7A4B00),
      warningContainer:
          isDark ? const Color(0xFF4A3500) : const Color(0xFFFFF3CD),
      onWarningContainer:
          isDark ? const Color(0xFFFFE082) : const Color(0xFF5C3700),
      neutralBadge: isDark ? const Color(0xFFBDBDBD) : const Color(0xFF424242),
      neutralBadgeContainer:
          isDark ? const Color(0xFF333634) : const Color(0xFFEEEEEE),
      favorite: isDark ? Colors.red.shade300 : Colors.red.shade600,
      liked: isDark ? Colors.green.shade300 : Colors.green.shade700,
      disliked: isDark ? Colors.orange.shade300 : const Color(0xFF9E3F00),
      subtleCardSurface:
          colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
      subtleCardBorder: colorScheme.outlineVariant.withValues(alpha: 0.6),
    );
  }

  @override
  AppDesignTokens copyWith({
    double? spaceXs,
    double? spaceSm,
    double? spaceMd,
    double? spaceLg,
    double? spaceXl,
    double? spaceXxl,
    double? radiusSm,
    double? radiusMd,
    double? radiusLg,
    double? radiusSheet,
    Color? success,
    Color? successContainer,
    Color? onSuccessContainer,
    Color? warning,
    Color? warningContainer,
    Color? onWarningContainer,
    Color? neutralBadge,
    Color? neutralBadgeContainer,
    Color? favorite,
    Color? liked,
    Color? disliked,
    Color? subtleCardSurface,
    Color? subtleCardBorder,
  }) {
    return AppDesignTokens(
      spaceXs: spaceXs ?? this.spaceXs,
      spaceSm: spaceSm ?? this.spaceSm,
      spaceMd: spaceMd ?? this.spaceMd,
      spaceLg: spaceLg ?? this.spaceLg,
      spaceXl: spaceXl ?? this.spaceXl,
      spaceXxl: spaceXxl ?? this.spaceXxl,
      radiusSm: radiusSm ?? this.radiusSm,
      radiusMd: radiusMd ?? this.radiusMd,
      radiusLg: radiusLg ?? this.radiusLg,
      radiusSheet: radiusSheet ?? this.radiusSheet,
      success: success ?? this.success,
      successContainer: successContainer ?? this.successContainer,
      onSuccessContainer: onSuccessContainer ?? this.onSuccessContainer,
      warning: warning ?? this.warning,
      warningContainer: warningContainer ?? this.warningContainer,
      onWarningContainer: onWarningContainer ?? this.onWarningContainer,
      neutralBadge: neutralBadge ?? this.neutralBadge,
      neutralBadgeContainer:
          neutralBadgeContainer ?? this.neutralBadgeContainer,
      favorite: favorite ?? this.favorite,
      liked: liked ?? this.liked,
      disliked: disliked ?? this.disliked,
      subtleCardSurface: subtleCardSurface ?? this.subtleCardSurface,
      subtleCardBorder: subtleCardBorder ?? this.subtleCardBorder,
    );
  }

  @override
  AppDesignTokens lerp(ThemeExtension<AppDesignTokens>? other, double t) {
    if (other is! AppDesignTokens) return this;
    return AppDesignTokens(
      spaceXs: spaceXs + (other.spaceXs - spaceXs) * t,
      spaceSm: spaceSm + (other.spaceSm - spaceSm) * t,
      spaceMd: spaceMd + (other.spaceMd - spaceMd) * t,
      spaceLg: spaceLg + (other.spaceLg - spaceLg) * t,
      spaceXl: spaceXl + (other.spaceXl - spaceXl) * t,
      spaceXxl: spaceXxl + (other.spaceXxl - spaceXxl) * t,
      radiusSm: radiusSm + (other.radiusSm - radiusSm) * t,
      radiusMd: radiusMd + (other.radiusMd - radiusMd) * t,
      radiusLg: radiusLg + (other.radiusLg - radiusLg) * t,
      radiusSheet: radiusSheet + (other.radiusSheet - radiusSheet) * t,
      success: Color.lerp(success, other.success, t)!,
      successContainer: Color.lerp(successContainer, other.successContainer, t)!,
      onSuccessContainer:
          Color.lerp(onSuccessContainer, other.onSuccessContainer, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningContainer: Color.lerp(warningContainer, other.warningContainer, t)!,
      onWarningContainer:
          Color.lerp(onWarningContainer, other.onWarningContainer, t)!,
      neutralBadge: Color.lerp(neutralBadge, other.neutralBadge, t)!,
      neutralBadgeContainer:
          Color.lerp(neutralBadgeContainer, other.neutralBadgeContainer, t)!,
      favorite: Color.lerp(favorite, other.favorite, t)!,
      liked: Color.lerp(liked, other.liked, t)!,
      disliked: Color.lerp(disliked, other.disliked, t)!,
      subtleCardSurface:
          Color.lerp(subtleCardSurface, other.subtleCardSurface, t)!,
      subtleCardBorder: Color.lerp(subtleCardBorder, other.subtleCardBorder, t)!,
    );
  }
}

/// Safe [BuildContext] accessor for [AppDesignTokens], falling back to
/// [ColorScheme]-derived tokens when tests mount screens without [AppTheme].
extension AppTokensContext on BuildContext {
  AppDesignTokens get tokens {
    final theme = Theme.of(this);
    return theme.extension<AppDesignTokens>() ??
        AppDesignTokens.fromColorScheme(theme.colorScheme);
  }
}
