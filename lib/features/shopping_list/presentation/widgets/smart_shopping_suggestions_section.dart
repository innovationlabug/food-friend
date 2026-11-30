import 'package:flutter/material.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/string_normalizer.dart';
import '../../../../core/widgets/app_svg_icon.dart';
import '../../domain/shopping_suggestion.dart';

/// Displays actionable Spanish shopping suggestions derived from favorite,
/// liked, frequently cooked, and health-goal/nutrition-aligned recipes.
class SmartShoppingSuggestionsSection extends StatelessWidget {
  const SmartShoppingSuggestionsSection({
    super.key,
    required this.suggestions,
    required this.onAddIngredient,
  });

  /// Ranked suggestions to present to the user.
  final List<ShoppingSuggestion> suggestions;

  /// Callback triggered when the user taps to add a suggested missing ingredient.
  final ValueChanged<String> onAddIngredient;

  @override
  Widget build(BuildContext context) {
    if (suggestions.isEmpty) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final tokens = context.tokens;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Row(
            children: [
              AppSvgIcon(
                assetName: 'sparkles',
                size: 20,
                color: colorScheme.primary,
              ),
              SizedBox(width: tokens.spaceSm),
              Expanded(
                child: Text(
                  'Sugerencias para tu lista',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: tokens.spaceXs),
        Text(
          'Te faltan pocos ingredientes para preparar estas recetas.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        SizedBox(height: tokens.spaceMd),
        AdaptiveCardGrid(
          itemCount: suggestions.length,
          spacing: tokens.spaceMd,
          itemBuilder: (context, index) =>
              _buildSuggestionCard(context, suggestions[index]),
        ),
      ],
    );
  }

  Widget _buildSuggestionCard(
    BuildContext context,
    ShoppingSuggestion suggestion,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final tokens = context.tokens;
    final (String iconName, Color containerColor, Color iconColor) =
        _iconStyle(colorScheme, suggestion);

    return Card(
      key: ValueKey('shopping_suggestion_${suggestion.recipe.id}'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: EdgeInsets.all(tokens.spaceMd + 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: containerColor,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: AppSvgIcon(
                    assetName: iconName,
                    size: 18,
                    color: iconColor,
                  ),
                ),
                SizedBox(width: tokens.spaceMd),
                Expanded(
                  child: Text(
                    suggestion.message,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: tokens.spaceMd),
            Wrap(
              spacing: tokens.spaceSm,
              runSpacing: tokens.spaceSm,
              children: suggestion.missingIngredients.map((ingredient) {
                final normalizedIngredient =
                    StringNormalizer.normalize(ingredient);
                return Tooltip(
                  message: 'Agregar $ingredient a tu lista de compras',
                  child: OutlinedButton.icon(
                    key: ValueKey(
                      'add_suggestion_${suggestion.recipe.id}_$normalizedIngredient',
                    ),
                    onPressed: () => onAddIngredient(ingredient),
                    icon: AppSvgIcon(
                      assetName: 'plus',
                      size: 16,
                      color: colorScheme.primary,
                    ),
                    label: Text(
                      'Agregar $ingredient',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.symmetric(
                        horizontal: tokens.spaceMd,
                        vertical: 10,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  (String, Color, Color) _iconStyle(
    ColorScheme colorScheme,
    ShoppingSuggestion suggestion,
  ) {
    return switch (suggestion.source) {
      ShoppingSuggestionSource.favorite => (
          'heart',
          colorScheme.primaryContainer,
          colorScheme.onPrimaryContainer,
        ),
      ShoppingSuggestionSource.liked => (
          'thumb_up',
          colorScheme.primaryContainer,
          colorScheme.onPrimaryContainer,
        ),
      ShoppingSuggestionSource.frequentlyCooked => (
          'restaurant',
          colorScheme.secondaryContainer,
          colorScheme.onSecondaryContainer,
        ),
      ShoppingSuggestionSource.healthGoal => (
          suggestion.matchedGoal?.iconName ?? 'nutrition',
          colorScheme.primaryContainer,
          colorScheme.onPrimaryContainer,
        ),
      ShoppingSuggestionSource.nutritionTip => (
          'nutrition',
          colorScheme.primaryContainer,
          colorScheme.onPrimaryContainer,
        ),
    };
  }
}
