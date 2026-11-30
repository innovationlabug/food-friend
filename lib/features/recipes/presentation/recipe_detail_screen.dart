import 'package:flutter/material.dart';
import '../../../core/responsive/responsive_layout.dart';
import '../../../core/settings/settings_controller.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/string_normalizer.dart';
import '../../../core/widgets/adaptive_app_scaffold.dart';
import '../../../core/widgets/app_navigation_drawer.dart';
import '../../../core/widgets/app_svg_icon.dart';
import '../../ingredients/data/ingredient_storage_service.dart';
import '../../ingredients/domain/ingredient.dart';
import '../../nutrition/data/health_goal_evaluator.dart';
import '../../nutrition/data/health_goal_storage_service.dart';
import '../../nutrition/domain/recipe_goal_match.dart';
import '../../pricing/data/ingredient_price_storage_service.dart';
import '../../pricing/data/recipe_cost_calculator.dart';
import '../../pricing/domain/recipe_comparison.dart';
import '../../sales/data/fallback_sales_data.dart';
import '../../sales/data/sales_service.dart';
import '../../sales/domain/supermarket_deal.dart';
import '../../shopping_list/data/shopping_list_storage_service.dart';
import '../data/ingredient_replacement_service.dart';
import '../data/local_recipe_dataset.dart';
import '../data/recipe_history_service.dart';
import '../data/recipe_search_service.dart';
import '../domain/ingredient_replacement.dart';
import '../domain/recipe.dart';
import '../domain/recipe_ingredient.dart';
import '../domain/recipe_preference.dart';
import '../domain/recipe_search_result.dart';
import 'widgets/home_vs_takeout_card.dart';
import 'widgets/pantry_depletion_sheet.dart';
import 'widgets/recipe_preference_style.dart';

/// Detailed view for a single recipe.
/// Displays title, required ingredients (highlighting available vs. missing items),
/// step-by-step preparation instructions, variations, and cooking history actions in Spanish.
class RecipeDetailScreen extends StatefulWidget {
  const RecipeDetailScreen({
    super.key,
    required this.recipe,
    this.matchedIngredients = const [],
    this.missingIngredients = const [],
    this.previousRecipeIds = const [],
    this.goalMatch = RecipeGoalMatch.empty,
    this.availabilityReplacements = const [],
    this.healthGoalReplacements = const [],
    this.historyService,
    this.shoppingListService,
    this.ingredientStorageService,
    this.healthGoalStorageService,
    this.priceStorageService,
    this.salesService,
  });

  factory RecipeDetailScreen.fromResult({
    Key? key,
    required RecipeSearchResult result,
    List<String> previousRecipeIds = const [],
    RecipeHistoryService? historyService,
    ShoppingListStorageService? shoppingListService,
    IngredientStorageService? ingredientStorageService,
    HealthGoalStorageService? healthGoalStorageService,
    IngredientPriceStorageService? priceStorageService,
    SalesService? salesService,
  }) {
    return RecipeDetailScreen(
      key: key,
      recipe: result.recipe,
      matchedIngredients: result.matchedIngredients,
      missingIngredients: result.missingIngredients,
      previousRecipeIds: previousRecipeIds,
      goalMatch: result.goalMatch,
      availabilityReplacements: result.availabilityReplacements,
      healthGoalReplacements: result.healthGoalReplacements,
      historyService: historyService,
      shoppingListService: shoppingListService,
      ingredientStorageService: ingredientStorageService,
      healthGoalStorageService: healthGoalStorageService,
      priceStorageService: priceStorageService,
      salesService: salesService,
    );
  }

  final Recipe recipe;
  final List<RecipeIngredient> matchedIngredients;
  final List<RecipeIngredient> missingIngredients;
  final List<String> previousRecipeIds;
  final RecipeGoalMatch goalMatch;
  final List<AvailabilityReplacement> availabilityReplacements;
  final List<HealthGoalReplacement> healthGoalReplacements;
  final RecipeHistoryService? historyService;
  final ShoppingListStorageService? shoppingListService;
  final IngredientStorageService? ingredientStorageService;
  final HealthGoalStorageService? healthGoalStorageService;
  final IngredientPriceStorageService? priceStorageService;
  final SalesService? salesService;

  @override
  State<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends State<RecipeDetailScreen> {
  late final RecipeHistoryService _historyService;
  late final ShoppingListStorageService _shoppingListService;
  late final IngredientStorageService _ingredientStorageService;
  late final HealthGoalStorageService _healthGoalStorageService;
  late final IngredientPriceStorageService _priceStorageService;
  late final SalesService _salesService;
  late RecipeGoalMatch _goalMatch;
  late List<AvailabilityReplacement> _availabilityReplacements;
  late List<HealthGoalReplacement> _healthGoalReplacements;
  late RecipeHomeVsTakeoutComparison _homeVsTakeoutComparison;
  bool _isCookedToday = false;
  int _timesCooked = 0;
  RecipePreference _preference = RecipePreference.none;
  bool _isLoadingHistory = true;
  Set<String> _shoppingListNormalizedNames = {};
  List<RecipeIngredient> _pantryMatched = const [];
  List<RecipeIngredient> _pantryMissing = const [];
  bool _resolvedFromPantry = false;

  @override
  void initState() {
    super.initState();
    _ingredientStorageService =
        widget.ingredientStorageService ?? IngredientStorageService();
    _historyService = widget.historyService ??
        RecipeHistoryService(
          ingredientStorageService: _ingredientStorageService,
        );
    _shoppingListService = widget.shoppingListService ??
        ShoppingListStorageService(
          pantryStorageService: _ingredientStorageService,
        );
    _healthGoalStorageService =
        widget.healthGoalStorageService ?? HealthGoalStorageService();
    _priceStorageService =
        widget.priceStorageService ?? IngredientPriceStorageService();
    _salesService = widget.salesService ?? SalesService();
    _goalMatch = widget.goalMatch;
    _availabilityReplacements = widget.availabilityReplacements;
    _healthGoalReplacements = widget.healthGoalReplacements;
    final settings = SettingsController.instance;
    _homeVsTakeoutComparison = RecipeCostCalculator.compareRecipe(
      widget.recipe,
      deals: settings.enableSupermarketDeals
          ? FallbackSalesData.deals
          : const <SupermarketDeal>[],
    );
    SettingsController.instance.addListener(_onSettingsChanged);
    _refreshFeatureDependentState();
    if (widget.matchedIngredients.isEmpty && widget.missingIngredients.isEmpty) {
      _resolveIngredientsFromPantry();
    }
  }

  void _onSettingsChanged() {
    if (!mounted) return;
    _refreshFeatureDependentState();
    if (widget.matchedIngredients.isEmpty && widget.missingIngredients.isEmpty) {
      _resolveIngredientsFromPantry();
    }
    setState(() {});
  }

  Future<void> _refreshFeatureDependentState() async {
    await SettingsController.instance.load();
    if (!mounted) return;
    _loadHistoryStatus();
    _loadShoppingListStatus();
    _loadPricingComparison();
    _loadGoalMatchAndSwaps();
  }

  @override
  void dispose() {
    SettingsController.instance.removeListener(_onSettingsChanged);
    super.dispose();
  }

  Future<void> _loadPricingComparison() async {
    final settings = SettingsController.instance;
    if (!settings.enableGtqPricing) return;

    final results = await Future.wait<dynamic>([
      _priceStorageService.getPrices(),
      if (settings.enableSupermarketDeals)
        _salesService.getCachedOrFallbackDeals()
      else
        Future<List<SupermarketDeal>>.value(const <SupermarketDeal>[]),
    ]);
    if (!mounted) return;
    final savedPrices = results[0] as Map<String, dynamic>;
    final deals = results[1] as List<dynamic>;
    setState(() {
      _homeVsTakeoutComparison = RecipeCostCalculator.compareRecipe(
        widget.recipe,
        savedPrices: savedPrices.cast(),
        deals: deals.cast(),
      );
    });
  }

  Future<void> _loadGoalMatchAndSwaps() async {
    final settings = SettingsController.instance;
    if (!settings.enableNutritionAndGoals) {
      if (mounted) {
        setState(() {
          _goalMatch = RecipeGoalMatch.empty;
          _healthGoalReplacements = const [];
        });
      }
      return;
    }

    final goals = await _healthGoalStorageService.getSelectedGoals();
    if (!mounted || goals.isEmpty) return;

    final evaluated = !_goalMatch.hasMatch
        ? HealthGoalEvaluator.evaluateRecipe(widget.recipe, goals)
        : _goalMatch;

    List<HealthGoalReplacement> swaps = settings.enableIngredientReplacements
        ? _healthGoalReplacements
        : const [];
    if (settings.enableIngredientReplacements && swaps.isEmpty) {
      final pantry = await _ingredientStorageService.getIngredients();
      if (!mounted) return;
      swaps = IngredientReplacementService.findHealthGoalReplacements(
        recipe: widget.recipe,
        activeHealthGoals: goals,
        availableIngredientNames: pantry.map((e) => e.name).toList(),
      );
    }

    if (evaluated.hasMatch || swaps.isNotEmpty) {
      setState(() {
        _goalMatch = evaluated;
        _healthGoalReplacements = swaps;
      });
    }
  }

  Future<void> _resolveIngredientsFromPantry() async {
    final stored = await _ingredientStorageService.getIngredients();
    if (!mounted) return;
    final userNames = stored.map((item) => item.name).toList();
    final userInputsLower =
        userNames.map(StringNormalizer.normalize).toSet();

    final matched = <RecipeIngredient>[];
    final missing = <RecipeIngredient>[];
    for (final ing in widget.recipe.ingredients) {
      final hasMatch = userInputsLower.any(
        (input) => RecipeSearchService.isIngredientMatch(input, ing.normalizedName),
      );
      if (hasMatch) {
        matched.add(ing);
      } else {
        missing.add(ing);
      }
    }

    final replacements = SettingsController.instance.enableIngredientReplacements
        ? IngredientReplacementService.findAvailabilityReplacements(
            missingIngredients: missing,
            availableIngredientNames: userNames,
          )
        : const <AvailabilityReplacement>[];

    setState(() {
      _pantryMatched = matched;
      _pantryMissing = missing;
      _availabilityReplacements = replacements;
      _resolvedFromPantry = true;
    });
  }

  Future<void> _loadShoppingListStatus() async {
    final items = await _shoppingListService.getIngredients();
    if (!mounted) return;
    setState(() {
      _shoppingListNormalizedNames =
          items.map((item) => StringNormalizer.normalize(item.name)).toSet();
    });
  }

  Future<void> _addMissingToShoppingList(RecipeIngredient ingredient) async {
    final messenger = ScaffoldMessenger.of(context);
    final normalized = ingredient.normalizedName;

    if (_shoppingListNormalizedNames.contains(normalized)) {
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text('"${ingredient.name}" ya está en tu lista de compras'),
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }

    final updated = await _shoppingListService.addIngredient(
      Ingredient(name: ingredient.name),
    );
    if (!mounted) return;

    setState(() {
      _shoppingListNormalizedNames =
          updated.map((item) => StringNormalizer.normalize(item.name)).toSet();
    });

    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text('"${ingredient.name}" agregado a la lista de compras'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _addAllMissingToShoppingList(
    List<RecipeIngredient> missing,
  ) async {
    final toAdd = missing
        .where((i) => !_shoppingListNormalizedNames.contains(i.normalizedName))
        .map((i) => Ingredient(name: i.name))
        .toList();

    if (toAdd.isEmpty) return;

    final updated = await _shoppingListService.addIngredients(toAdd);
    if (!mounted) return;

    setState(() {
      _shoppingListNormalizedNames =
          updated.map((item) => StringNormalizer.normalize(item.name)).toSet();
    });

    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          toAdd.length == 1
              ? '"${toAdd.first.name}" agregado a la lista de compras'
              : '${toAdd.length} ingredientes agregados a la lista de compras',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _loadHistoryStatus() async {
    if (!SettingsController.instance.enableRecipeManagement) {
      if (!mounted) return;
      setState(() {
        _timesCooked = 0;
        _isCookedToday = false;
        _preference = RecipePreference.none;
        _isLoadingHistory = false;
      });
      return;
    }
    final record = await _historyService.getRecord(widget.recipe.id);
    if (!mounted) return;
    setState(() {
      _timesCooked = record.timesCooked;
      _isCookedToday = record.isCookedToday();
      _preference = record.preference;
      _isLoadingHistory = false;
    });
  }

  Future<void> _handleCookedTap() async {
    final messenger = ScaffoldMessenger.of(context);
    final trackHistory = SettingsController.instance.enableRecipeManagement;

    if (trackHistory) {
      if (_isCookedToday) {
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Esta receta ya fue registrada como cocinada hoy.'),
            duration: Duration(seconds: 2),
          ),
        );
        return;
      }

      final updated = await _historyService.recordCooked(widget.recipe);
      if (!mounted) return;

      setState(() {
        _timesCooked = updated.timesCooked;
        _isCookedToday = true;
      });
    }

    final pantry = await _ingredientStorageService.getIngredients();
    if (!mounted) return;

    final matchingPantry = RecipeSearchService.findMatchingPantryIngredients(
      widget.recipe,
      pantry,
    );

    if (matchingPantry.isEmpty) {
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        const SnackBar(
          content: Text('¡Receta registrada como cocinada!'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    final selection = await showPantryDepletionSheet(
      context,
      recipeTitle: widget.recipe.title,
      matchingIngredients: matchingPantry,
    );
    if (!mounted) return;

    if (selection != null && selection.depletedIngredients.isNotEmpty) {
      await _historyService.applyPantryDepletion(
        depletedIngredients: selection.depletedIngredients,
        addToShoppingList: selection.addToShoppingList,
        shoppingListService: _shoppingListService,
        ingredientStorageService: _ingredientStorageService,
      );
      if (!mounted) return;

      await _resolveIngredientsFromPantry();
      await _loadShoppingListStatus();
      if (!mounted) return;

      final count = selection.depletedIngredients.length;
      final singleName = selection.depletedIngredients.first.name;
      final String message;
      if (selection.addToShoppingList) {
        message = count == 1
            ? 'Receta cocinada. "$singleName" pasó a Lista de compras.'
            : 'Receta cocinada. $count ingredientes pasaron a Lista de compras.';
      } else {
        message = count == 1
            ? 'Receta cocinada. "$singleName" se quitó de Mis ingredientes.'
            : 'Receta cocinada. $count ingredientes se quitaron de Mis ingredientes.';
      }

      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(seconds: 3),
        ),
      );
      return;
    }

    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      const SnackBar(
        content: Text('¡Receta registrada como cocinada!'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _handlePreferenceToggle(RecipePreference target) async {
    final newPref = _preference == target ? RecipePreference.none : target;
    final updated = await _historyService.setPreference(
      widget.recipe.id,
      newPref,
      recipe: widget.recipe,
    );
    if (!mounted) return;

    setState(() {
      _preference = updated.preference;
    });

    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          newPref == RecipePreference.none
              ? 'Preferencia eliminada'
              : newPref == RecipePreference.never
                  ? 'Receta oculta de sugerencias'
                  : 'Marcada como ${newPref.label}',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final recipe = widget.recipe;
    final tokens = context.tokens;
    final matchedIngredients = widget.matchedIngredients;
    final missingIngredients = widget.missingIngredients;

    late final List<RecipeIngredient> effectiveMatched;
    late final List<RecipeIngredient> effectiveMissing;
    if (_resolvedFromPantry) {
      effectiveMatched = _pantryMatched;
      effectiveMissing = _pantryMissing;
    } else if (matchedIngredients.isEmpty && missingIngredients.isEmpty) {
      effectiveMatched = const [];
      effectiveMissing = recipe.ingredients;
    } else {
      final matchedSet = matchedIngredients.map((i) => i.normalizedName).toSet();
      effectiveMatched = matchedIngredients.isNotEmpty
          ? matchedIngredients
          : recipe.ingredients
              .where((i) => matchedSet.contains(i.normalizedName))
              .toList();
      effectiveMissing = missingIngredients.isNotEmpty
          ? missingIngredients
          : recipe.ingredients
              .where((i) => !matchedSet.contains(i.normalizedName))
              .toList();
    }

    return AdaptiveAppScaffold(
      showBottomNavigation: false,
      showNavigationRail: false,
      appBar: AppBar(
        leadingWidth: appBarLeadingWidth(context),
        leading: const AppBarLeading(),
        title: Text(recipe.title, overflow: TextOverflow.ellipsis),
      ),
      body: SafeArea(
        child: ResponsiveContainer(
          padding: EdgeInsets.symmetric(
            horizontal: 20,
            vertical: tokens.spaceLg,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(context),
                SizedBox(height: tokens.spaceLg),
                _buildMetadataRow(context),
                if (SettingsController.instance.enableNutritionAndGoals &&
                    _goalMatch.hasMatch) ...[
                  SizedBox(height: tokens.spaceMd),
                  _buildGoalAlignmentCard(context),
                ],
                SizedBox(height: tokens.spaceLg),
                _buildActionButtons(context),
                if (SettingsController.instance.enableGtqPricing) ...[
                  SizedBox(height: tokens.spaceLg),
                  HomeVsTakeoutCard(comparison: _homeVsTakeoutComparison),
                ],
                SizedBox(height: tokens.spaceXl),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final useTwoColumns =
                        constraints.maxWidth >= Breakpoints.desktop - 120;
                    if (useTwoColumns) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 5,
                            child: _buildIngredientsSection(
                              context,
                              matched: effectiveMatched,
                              missing: effectiveMissing,
                            ),
                          ),
                          const SizedBox(width: 28),
                          Expanded(
                            flex: 6,
                            child: _buildInstructionsSection(context),
                          ),
                        ],
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildIngredientsSection(
                          context,
                          matched: effectiveMatched,
                          missing: effectiveMissing,
                        ),
                        SizedBox(height: tokens.spaceXl),
                        _buildInstructionsSection(context),
                      ],
                    );
                  },
                ),
                SizedBox(height: tokens.spaceXxl),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final tokens = context.tokens;
    final recipe = widget.recipe;

    final titleWidget = Semantics(
      header: true,
      child: Text(
        recipe.title,
        style: theme.textTheme.headlineSmall?.copyWith(
          fontWeight: FontWeight.bold,
          color: colorScheme.onSurface,
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.previousRecipeIds.isEmpty)
          Hero(
            tag: 'recipe_title_${recipe.id}',
            flightShuttleBuilder: (_, _, _, _, toHeroContext) => Material(
              type: MaterialType.transparency,
              child: toHeroContext.widget,
            ),
            child: titleWidget,
          )
        else
          titleWidget,
        if (recipe.description != null && recipe.description!.isNotEmpty) ...[
          SizedBox(height: tokens.spaceSm),
          Text(
            recipe.description!,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildMetadataRow(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final recipe = widget.recipe;

    final items = <Widget>[];

    if (recipe.totalTimeMinutes != null) {
      items.add(_buildMetaItem(
        context,
        iconName: 'timer',
        label: '${recipe.totalTimeMinutes} min',
      ));
    }

    if (recipe.servings != null) {
      items.add(_buildMetaItem(
        context,
        iconName: 'people',
        label: '${recipe.servings} porciones',
      ));
    }

    if (recipe.category != null) {
      items.add(_buildMetaItem(
        context,
        iconName: 'restaurant',
        label: recipe.category!,
      ));
    }

    if (recipe.difficulty != null) {
      items.add(_buildMetaItem(
        context,
        iconName: 'difficulty',
        label: recipe.difficulty!,
      ));
    }

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: tokens.spaceLg,
        vertical: tokens.spaceMd,
      ),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(tokens.radiusMd),
      ),
      child: Wrap(
        spacing: tokens.spaceLg,
        runSpacing: tokens.spaceSm,
        children: items,
      ),
    );
  }

  Widget _buildGoalAlignmentCard(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final tokens = context.tokens;

    return Container(
      key: const ValueKey('recipe_goal_alignment_card'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colorScheme.primaryContainer.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(tokens.radiusMd),
        border: Border.all(
          color: colorScheme.primary.withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Row(
              children: [
                AppSvgIcon(
                  assetName: 'nutrition',
                  size: 18,
                  color: colorScheme.primary,
                ),
                SizedBox(width: tokens.spaceSm),
                Expanded(
                  child: Text(
                    'Alineado con tus metas de salud',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: tokens.spaceSm),
          for (int i = 0; i < _goalMatch.reasons.length; i++) ...[
            Text(
              _goalMatch.reasons[i].message,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurface,
                height: 1.35,
              ),
            ),
            if (i < _goalMatch.reasons.length - 1) const SizedBox(height: 6),
          ],
        ],
      ),
    );
  }

  Widget _buildMetaItem(
    BuildContext context, {
    required String iconName,
    required String label,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppSvgIcon(assetName: iconName, size: 18, color: colorScheme.primary),
        const SizedBox(width: 6),
        Text(
          label,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: colorScheme.onSurface,
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons(BuildContext context) {
    final recipe = widget.recipe;
    final tokens = context.tokens;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildCookedButton(context),
        if (recipe.hasVariations) ...[
          SizedBox(height: tokens.spaceMd),
          _buildVariationsButton(context),
        ],
        if (SettingsController.instance.enableRecipeManagement) ...[
          SizedBox(height: tokens.spaceLg),
          _buildPreferencesSection(context),
        ],
      ],
    );
  }

  Widget _buildPreferencesSection(BuildContext context) {
    final tokens = context.tokens;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: tokens.subtleCardSurface,
        borderRadius: BorderRadius.circular(tokens.radiusMd),
        border: Border.all(color: tokens.subtleCardBorder),
      ),
      child: Wrap(
        spacing: tokens.spaceSm,
        runSpacing: tokens.spaceSm,
        children: [
          for (final pref in [
            RecipePreference.favorite,
            RecipePreference.liked,
            RecipePreference.disliked,
            RecipePreference.never,
          ])
            _buildPreferenceChip(
              context,
              preference: pref,
              iconName: RecipePreferenceStyle.iconFor(pref),
              label: RecipePreferenceStyle.labelFor(
                pref,
                isSelected: _preference == pref,
              ),
              activeColor: RecipePreferenceStyle.colorFor(context, pref),
            ),
        ],
      ),
    );
  }

  Widget _buildPreferenceChip(
    BuildContext context, {
    required RecipePreference preference,
    required String iconName,
    required String label,
    required Color activeColor,
  }) {
    final isSelected = _preference == preference;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return FilterChip(
      selected: isSelected,
      showCheckmark: false,
      avatar: AppSvgIcon(
        assetName: iconName,
        size: 16,
        color: isSelected ? activeColor : colorScheme.onSurfaceVariant,
      ),
      label: Text(label),
      labelStyle: theme.textTheme.labelMedium?.copyWith(
        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
        color: isSelected ? activeColor : colorScheme.onSurface,
      ),
      selectedColor: activeColor.withValues(alpha: 0.14),
      backgroundColor: colorScheme.surface,
      side: BorderSide(
        color: isSelected
            ? activeColor
            : colorScheme.outlineVariant.withValues(alpha: 0.6),
        width: isSelected ? 1.5 : 1.0,
      ),
      onSelected: (_) => _handlePreferenceToggle(preference),
    );
  }

  Widget _buildCookedButton(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final trackHistory = SettingsController.instance.enableRecipeManagement;

    if (trackHistory && _isCookedToday) {
      return FilledButton.tonalIcon(
        onPressed: _handleCookedTap,
        icon: AppSvgIcon(
          assetName: 'check',
          size: 18,
          color: colorScheme.onSecondaryContainer,
        ),
        label: Text(
          _timesCooked > 1
              ? 'Cocinada hoy (Total: $_timesCooked veces)'
              : 'Cocinada hoy (1 vez)',
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    }

    return OutlinedButton.icon(
      onPressed: _isLoadingHistory ? null : _handleCookedTap,
      icon: AppSvgIcon(
        assetName: 'check',
        size: 18,
        color: colorScheme.primary,
      ),
      label: Text(
        trackHistory && _timesCooked > 0
            ? 'Lo cociné ($_timesCooked veces)'
            : 'Lo cociné',
        style: theme.textTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.bold,
          color: colorScheme.primary,
        ),
      ),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        side: BorderSide(color: colorScheme.primary),
      ),
    );
  }

  Widget _buildVariationsButton(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final recipe = widget.recipe;

    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        side: BorderSide(color: colorScheme.primary),
      ),
      icon: AppSvgIcon(
        assetName: 'restaurant',
        size: 18,
        color: colorScheme.primary,
      ),
      label: Text(
        'Ver variaciones (${recipe.variations.length})',
        style: theme.textTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.bold,
          color: colorScheme.primary,
        ),
      ),
      onPressed: () => _showVariationsSheet(context),
    );
  }

  void _showVariationsSheet(BuildContext rootContext) {
    final theme = Theme.of(rootContext);
    final colorScheme = theme.colorScheme;
    final tokens = rootContext.tokens;
    final dataset = LocalRecipeDataset.instance;
    final recipe = widget.recipe;
    final previousRecipeIds = widget.previousRecipeIds;

    showModalBottomSheet<void>(
      context: rootContext,
      isScrollControlled: true,
      backgroundColor: colorScheme.surface,
      constraints: const BoxConstraints(maxWidth: 600),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(tokens.radiusSheet),
        ),
      ),
      builder: (bottomSheetContext) {
        return SafeArea(
          top: false,
          child: DraggableScrollableSheet(
            initialChildSize: 0.6,
            minChildSize: 0.4,
            maxChildSize: 0.9,
            expand: false,
            builder: (sheetContext, scrollController) {
              return Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: colorScheme.outlineVariant,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    Semantics(
                      header: true,
                      child: Row(
                        children: [
                          AppSvgIcon(
                            assetName: 'restaurant',
                            size: 20,
                            color: colorScheme.primary,
                          ),
                          SizedBox(width: tokens.spaceSm),
                          Expanded(
                            child: Text(
                              'Variaciones de la receta',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Cambia 1 o 2 ingredientes para disfrutar un plato diferente:',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    SizedBox(height: tokens.spaceLg),
                    Expanded(
                      child: ListView.separated(
                        controller: scrollController,
                        itemCount: recipe.variations.length,
                        separatorBuilder: (_, _) =>
                            SizedBox(height: tokens.spaceMd),
                        itemBuilder: (context, index) {
                          final variation = recipe.variations[index];
                          final linkedRecipe =
                              dataset.getRecipeById(variation.recipeId);

                          return Card(
                            elevation: 0,
                            color: tokens.subtleCardSurface,
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(tokens.radiusMd),
                              side: BorderSide(color: tokens.subtleCardBorder),
                            ),
                            child: InkWell(
                              borderRadius:
                                  BorderRadius.circular(tokens.radiusMd),
                              onTap: linkedRecipe == null
                                  ? null
                                  : () {
                                      if (previousRecipeIds
                                          .contains(linkedRecipe.id)) {
                                        Navigator.popUntil(
                                          rootContext,
                                          (route) =>
                                              route.settings.name ==
                                                  'recipe_${linkedRecipe.id}' ||
                                              (route.isFirst &&
                                                  previousRecipeIds.first ==
                                                      linkedRecipe.id),
                                        );
                                      } else {
                                        Navigator.pop(bottomSheetContext);

                                        if (previousRecipeIds.isNotEmpty) {
                                          Navigator.pushReplacement(
                                            rootContext,
                                            MaterialPageRoute(
                                              settings: RouteSettings(
                                                name:
                                                    'recipe_${linkedRecipe.id}',
                                              ),
                                              builder: (_) =>
                                                  RecipeDetailScreen(
                                                recipe: linkedRecipe,
                                                previousRecipeIds:
                                                    previousRecipeIds,
                                                historyService: _historyService,
                                                shoppingListService:
                                                    _shoppingListService,
                                                ingredientStorageService:
                                                    _ingredientStorageService,
                                                healthGoalStorageService:
                                                    _healthGoalStorageService,
                                                priceStorageService:
                                                    _priceStorageService,
                                                salesService: _salesService,
                                              ),
                                            ),
                                          );
                                        } else {
                                          Navigator.push(
                                            rootContext,
                                            MaterialPageRoute(
                                              settings: RouteSettings(
                                                name:
                                                    'recipe_${linkedRecipe.id}',
                                              ),
                                              builder: (_) =>
                                                  RecipeDetailScreen(
                                                recipe: linkedRecipe,
                                                previousRecipeIds: [recipe.id],
                                                historyService: _historyService,
                                                shoppingListService:
                                                    _shoppingListService,
                                                ingredientStorageService:
                                                    _ingredientStorageService,
                                                healthGoalStorageService:
                                                    _healthGoalStorageService,
                                                priceStorageService:
                                                    _priceStorageService,
                                                salesService: _salesService,
                                              ),
                                            ),
                                          );
                                        }
                                      }
                                    },
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            variation.title,
                                            style: theme.textTheme.titleSmall
                                                ?.copyWith(
                                              fontWeight: FontWeight.bold,
                                              color: colorScheme.onSurface,
                                            ),
                                          ),
                                        ),
                                        AppSvgIcon(
                                          assetName: 'chevron_right',
                                          size: 20,
                                          color: colorScheme.primary,
                                        ),
                                      ],
                                    ),
                                    if (variation.description != null) ...[
                                      const SizedBox(height: 6),
                                      Text(
                                        variation.description!,
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                    if (variation.swappedIngredients.isNotEmpty) ...[
                                      SizedBox(height: tokens.spaceSm),
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 4,
                                        children: variation.swappedIngredients
                                            .map((item) {
                                          return Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: colorScheme
                                                  .primaryContainer
                                                  .withValues(alpha: 0.4),
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              item,
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                fontWeight: FontWeight.w600,
                                                color: colorScheme
                                                    .onPrimaryContainer,
                                              ),
                                            ),
                                          );
                                        }).toList(),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildIngredientsSection(
    BuildContext context, {
    required List<RecipeIngredient> matched,
    required List<RecipeIngredient> missing,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final tokens = context.tokens;
    final settings = SettingsController.instance;
    final replacementByMissingNorm = settings.enableIngredientReplacements
        ? <String, AvailabilityReplacement>{
            for (final rep in _availabilityReplacements)
              rep.missingIngredient.normalizedName: rep,
          }
        : const <String, AvailabilityReplacement>{};
    final isCookableWithReplacements = missing.isNotEmpty &&
        missing.every(
          (ing) => replacementByMissingNorm.containsKey(ing.normalizedName),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Semantics(
                header: true,
                child: Text(
                  'Ingredientes requeridos',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            SizedBox(width: tokens.spaceSm),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(tokens.radiusMd),
              ),
              child: Text(
                '${matched.length}/${widget.recipe.ingredients.length} listos',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onPrimaryContainer,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: tokens.spaceLg),
        if (isCookableWithReplacements) ...[
          Container(
            key: const ValueKey('detail_cookable_with_replacements_banner'),
            padding: EdgeInsets.all(tokens.spaceMd),
            decoration: BoxDecoration(
              color: colorScheme.secondaryContainer.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: colorScheme.primary.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppSvgIcon(
                  assetName: 'refresh',
                  size: 18,
                  color: colorScheme.onSecondaryContainer,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '¡Puedes cocinar este platillo hoy! Reemplaza los ingredientes faltantes con lo que ya tienes en casa.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurface,
                      fontWeight: FontWeight.w600,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],
        if (matched.isNotEmpty) ...[
          _buildSubSectionTitle(
            context,
            title: 'Tienes en casa (${matched.length})',
            color: colorScheme.primary,
            iconName: 'check_circle',
          ),
          SizedBox(height: tokens.spaceSm),
          ...matched.map((ing) => _buildIngredientRow(context, ing, isAvailable: true)),
          SizedBox(height: tokens.spaceLg),
        ],
        if (missing.isNotEmpty) ...[
          Row(
            children: [
              Expanded(
                child: _buildSubSectionTitle(
                  context,
                  title: 'Ingredientes adicionales necesarios (${missing.length})',
                  color: colorScheme.error,
                  iconName: 'shopping_cart',
                ),
              ),
              if (missing.any(
                (i) => !_shoppingListNormalizedNames.contains(i.normalizedName),
              ))
                TextButton.icon(
                  onPressed: () => _addAllMissingToShoppingList(missing),
                  icon: AppSvgIcon(
                    assetName: 'shopping_cart',
                    size: 16,
                    color: colorScheme.primary,
                  ),
                  label: const Text('Agregar todos'),
                ),
            ],
          ),
          SizedBox(height: tokens.spaceSm),
          ...missing.map(
            (ing) => _buildIngredientRow(
              context,
              ing,
              isAvailable: false,
              availabilityReplacement:
                  replacementByMissingNorm[ing.normalizedName],
            ),
          ),
        ],
        if (missing.isEmpty && matched.isNotEmpty) ...[
          Container(
            padding: EdgeInsets.all(tokens.spaceMd),
            decoration: BoxDecoration(
              color: tokens.successContainer,
              borderRadius: BorderRadius.circular(tokens.radiusSm),
              border: Border.all(
                color: colorScheme.primary.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              children: [
                AppSvgIcon(
                  assetName: 'thumb_up',
                  color: tokens.onSuccessContainer,
                  size: 20,
                ),
                SizedBox(width: tokens.spaceSm),
                Expanded(
                  child: Text(
                    '¡Excelente! Tienes todos los ingredientes necesarios para preparar este platillo.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: tokens.onSuccessContainer,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        if (settings.enableIngredientReplacements &&
            settings.enableNutritionAndGoals &&
            _healthGoalReplacements.isNotEmpty) ...[
          SizedBox(height: tokens.spaceLg),
          _buildHealthGoalReplacementsCard(context),
        ],
      ],
    );
  }

  Widget _buildHealthGoalReplacementsCard(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final tokens = context.tokens;

    return Container(
      key: const ValueKey('detail_health_goal_replacements_card'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tokens.subtleCardSurface,
        borderRadius: BorderRadius.circular(tokens.radiusMd),
        border: Border.all(color: tokens.subtleCardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Row(
              children: [
                AppSvgIcon(
                  assetName: 'sparkles',
                  size: 18,
                  color: colorScheme.primary,
                ),
                SizedBox(width: tokens.spaceSm),
                Expanded(
                  child: Text(
                    'Alternativas más saludables',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: tokens.spaceXs),
          Text(
            'Sugerencias según tus metas de salud:',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 10),
          for (int i = 0; i < _healthGoalReplacements.length; i++) ...[
            _buildHealthGoalReplacementItem(
              context,
              _healthGoalReplacements[i],
            ),
            if (i < _healthGoalReplacements.length - 1)
              const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }

  Widget _buildHealthGoalReplacementItem(
    BuildContext context,
    HealthGoalReplacement replacement,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final tokens = context.tokens;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: AppSvgIcon(
            assetName: 'nutrition',
            size: 15,
            color: colorScheme.primary,
          ),
        ),
        SizedBox(width: tokens.spaceSm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                replacement.message,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                replacement.reason,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.35,
                ),
              ),
              if (replacement.availableAlternativesInPantry.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(
                  'Disponible en tu despensa: ${replacement.availableAlternativesInPantry.join(', ')}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSubSectionTitle(
    BuildContext context, {
    required String title,
    required Color color,
    required String iconName,
  }) {
    final theme = Theme.of(context);

    return Semantics(
      header: true,
      child: Row(
        children: [
          AppSvgIcon(assetName: iconName, size: 18, color: color),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIngredientRow(
    BuildContext context,
    RecipeIngredient ingredient, {
    required bool isAvailable,
    AvailabilityReplacement? availabilityReplacement,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final tokens = context.tokens;
    final inShoppingList = !isAvailable &&
        _shoppingListNormalizedNames.contains(ingredient.normalizedName);

    return Padding(
      padding: EdgeInsets.only(bottom: tokens.spaceSm),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: 14,
          vertical: isAvailable ? 10 : 6,
        ),
        decoration: BoxDecoration(
          color: isAvailable
              ? colorScheme.surface
              : colorScheme.surfaceContainerHighest.withValues(alpha: 0.25),
          borderRadius: BorderRadius.circular(tokens.radiusSm),
          border: Border.all(
            color: isAvailable
                ? colorScheme.outlineVariant.withValues(alpha: 0.5)
                : colorScheme.outlineVariant.withValues(alpha: 0.25),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                AppSvgIcon(
                  assetName: isAvailable ? 'check_circle' : 'circle',
                  size: 18,
                  color: isAvailable ? colorScheme.primary : colorScheme.outline,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return Row(
                        children: [
                          Expanded(
                            child: Text(
                              ingredient.name,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: isAvailable
                                    ? colorScheme.onSurface
                                    : colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          SizedBox(width: tokens.spaceMd),
                          ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: constraints.maxWidth * 0.42,
                            ),
                            child: Text(
                              ingredient.displayAmount,
                              textAlign: TextAlign.end,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                if (!isAvailable) ...[
                  SizedBox(width: tokens.spaceXs),
                  IconButton(
                    tooltip: inShoppingList
                        ? 'En lista de compras'
                        : 'Agregar a lista de compras',
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    icon: AppSvgIcon(
                      assetName: inShoppingList ? 'check' : 'shopping_cart',
                      size: 18,
                      color: colorScheme.primary,
                    ),
                    onPressed: () => _addMissingToShoppingList(ingredient),
                  ),
                ],
              ],
            ),
            if (!isAvailable && availabilityReplacement != null) ...[
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: AppSvgIcon(
                      assetName: 'refresh',
                      size: 14,
                      color: colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      availabilityReplacement.message,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildInstructionsSection(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final tokens = context.tokens;
    final recipe = widget.recipe;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Instrucciones de preparación',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        SizedBox(height: tokens.spaceMd),
        ...recipe.instructions.asMap().entries.map((entry) {
          final stepIndex = entry.key + 1;
          final stepText = entry.value;

          return Padding(
            padding: EdgeInsets.only(bottom: tokens.spaceMd),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: colorScheme.primary,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '$stepIndex',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                SizedBox(width: tokens.spaceMd),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      stepText,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        height: 1.45,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}
