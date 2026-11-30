import 'package:flutter/material.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../domain/recipe_preference.dart';

/// Resolves brightness-aware accent colors and SVG icon names for
/// [RecipePreference] chips so active states remain WCAG-AA legible in both
/// light and dark themes.
class RecipePreferenceStyle {
  const RecipePreferenceStyle._();

  /// Returns the high-contrast foreground/border color for [preference] under
  /// the current [ThemeData] tokens.
  static Color colorFor(BuildContext context, RecipePreference preference) {
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return switch (preference) {
      RecipePreference.favorite => tokens.favorite,
      RecipePreference.liked => tokens.liked,
      RecipePreference.disliked => tokens.disliked,
      RecipePreference.never => colorScheme.error,
      RecipePreference.none => colorScheme.onSurfaceVariant,
    };
  }

  /// Returns the SVG asset name representing [preference].
  static String iconFor(RecipePreference preference) {
    return switch (preference) {
      RecipePreference.favorite => 'heart',
      RecipePreference.liked => 'thumb_up',
      RecipePreference.disliked => 'thumb_down',
      RecipePreference.never => 'block',
      RecipePreference.none => 'restaurant',
    };
  }

  /// Returns the Spanish display label for [preference], optionally reflecting
  /// whether it is already selected.
  static String labelFor(
    RecipePreference preference, {
    bool isSelected = false,
  }) {
    return switch (preference) {
      RecipePreference.favorite => 'Favorita',
      RecipePreference.liked => 'Me gustó',
      RecipePreference.disliked => 'No me gustó',
      RecipePreference.never => isSelected ? 'Oculta' : 'Ocultar',
      RecipePreference.none => 'Sin calificar',
    };
  }
}
