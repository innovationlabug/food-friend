import 'package:flutter/material.dart';
import '../../../core/navigation/app_route_observer.dart';
import '../../../core/responsive/responsive_layout.dart';
import '../../../core/settings/settings_controller.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../core/widgets/adaptive_app_scaffold.dart';
import '../../../core/widgets/app_navigation_drawer.dart';
import '../../../core/widgets/app_svg_icon.dart';
import '../../ingredients/data/ingredient_storage_service.dart';
import '../../ingredients/presentation/add_ingredient_screen.dart';
import '../../nutrition/data/health_goal_storage_service.dart';
import '../../nutrition/data/nutrition_service.dart';
import '../../nutrition/domain/health_goal.dart';
import '../../nutrition/domain/nutrition_tip.dart';
import '../../nutrition/presentation/nutrition_tips_screen.dart';
import '../../recipes/presentation/recipe_management_screen.dart';
import '../../recipes/presentation/recipe_suggestions_screen.dart';
import '../../sales/data/sales_matcher_service.dart';
import '../../sales/presentation/supermarket_deals_screen.dart';
import '../../sales/presentation/widgets/sales_alert_banner.dart';
import '../../shopping_list/presentation/shopping_list_screen.dart';

/// Main landing shell screen for Food Friend.
/// Displays all primary navigation panels simultaneously with dynamic sizing
/// driven by whether the user already has ingredients in their pantry.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    this.salesMatcherService,
  });

  final SalesMatcherService? salesMatcherService;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with RouteAware {
  final NutritionService _nutritionService = NutritionService();
  final IngredientStorageService _ingredientStorageService =
      IngredientStorageService();
  final HealthGoalStorageService _healthGoalStorageService =
      HealthGoalStorageService();
  late final SalesMatcherService _salesMatcherService =
      widget.salesMatcherService ?? SalesMatcherService();

  NutritionReport? _nutritionReport;
  SalesMatchReport? _salesReport;
  Set<HealthGoal> _activeGoals = <HealthGoal>{};
  int _ingredientCount = 0;
  bool _hasLoadedOnce = false;

  @override
  void initState() {
    super.initState();
    _loadHomeData();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null) {
      appRouteObserver.subscribe(this, route);
    }
  }

  @override
  void dispose() {
    appRouteObserver.unsubscribe(this);
    super.dispose();
  }

  @override
  void didPopNext() {
    _loadHomeData();
  }

  Future<void> _loadHomeData() async {
    await SettingsController.instance.load();
    final settings = SettingsController.instance;
    final previousCount = _ingredientCount;
    final wasLoaded = _hasLoadedOnce;

    final results = await Future.wait<dynamic>([
      _ingredientStorageService.getIngredients(),
      if (settings.enableNutritionAndGoals)
        _nutritionService.generateReport()
      else
        Future<NutritionReport?>.value(null),
      if (settings.enableNutritionAndGoals)
        _healthGoalStorageService.getSelectedGoals()
      else
        Future<Set<HealthGoal>>.value(<HealthGoal>{}),
      if (settings.enableSupermarketDeals)
        _salesMatcherService.loadAndMatch()
      else
        Future<SalesMatchReport?>.value(null),
    ]);
    if (!mounted) return;
    final nextCount = (results[0] as List).length;
    if (wasLoaded &&
        previousCount == 0 &&
        nextCount > 0 &&
        settings.startingPathStage == StartingPathStage.addIngredients) {
      await settings.advanceStartingPathToCook();
      if (!mounted) return;
    }

    setState(() {
      _hasLoadedOnce = true;
      _ingredientCount = nextCount;
      _nutritionReport = results[1] as NutritionReport?;
      _activeGoals = results[2] as Set<HealthGoal>;
      _salesReport = results[3] as SalesMatchReport?;
    });
  }

  Future<void> _openAddIngredientsOption(Widget screen) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => screen),
    );
    if (!mounted) return;
    final ingredients = await _ingredientStorageService.getIngredients();
    if (!mounted) return;
    if (SettingsController.instance.startingPathStage ==
            StartingPathStage.addIngredients &&
        ingredients.isNotEmpty) {
      await SettingsController.instance.advanceStartingPathToCook();
      if (!mounted) return;
    }
    await _loadHomeData();
  }

  Future<void> _openRecipeSuggestions(BuildContext context) async {
    final ingredients = await _ingredientStorageService.getIngredients();
    if (!context.mounted) return;

    if (SettingsController.instance.startingPathStage ==
        StartingPathStage.cook) {
      await SettingsController.instance.completeStartingPathHighlight();
      if (!context.mounted) return;
    }

    await RecipeSuggestionsScreen.navigate(
      context,
      selectedIngredientNames: ingredients.map((i) => i.name).toList(),
    );
    if (mounted) {
      await _loadHomeData();
    }
  }

  Future<void> _pushAndRefresh(Widget screen) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => screen),
    );
    if (mounted) {
      await _loadHomeData();
    }
  }

  String _nutritionCardDescription() {
    final report = _nutritionReport;
    if (report != null && report.hasCookingHistory) {
      if (report.tips.isEmpty) {
        return 'Tus comidas recientes están bien equilibradas.';
      }
      final count = report.tips.length;
      return count == 1
          ? 'Tienes 1 consejo de nutrición activo.'
          : 'Tienes $count consejos de nutrición activos.';
    }

    if (_activeGoals.isNotEmpty) {
      if (_activeGoals.length == 1) {
        return '1 meta activa: ${_activeGoals.first.shortLabel}.';
      }
      return '${_activeGoals.length} metas de salud activas.';
    }

    return 'Elige tus metas de salud y recibe consejos personalizados.';
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final hasIngredients = _ingredientCount > 0;

    return AdaptiveAppScaffold(
      currentDestination: AppDestination.home,
      showBottomNavigation: true,
      appBar: AppBar(
        leading: const AppMenuButton(),
        title: Row(
          children: [
            AppSvgIcon(
              assetName: 'restaurant',
              size: 24,
              color: colorScheme.primary,
            ),
            const SizedBox(width: 10),
            const Flexible(
              child: Text(
                'Food Friend',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          ListenableBuilder(
            listenable: ThemeController.instance,
            builder: (context, _) {
              final isDark = ThemeController.instance.isDarkMode;
              return IconButton(
                tooltip: isDark
                    ? 'Cambiar a modo claro'
                    : 'Cambiar a modo oscuro',
                icon: AppSvgIcon(
                  assetName: isDark ? 'sun' : 'moon',
                  size: 20,
                  color: colorScheme.onSurface,
                ),
                onPressed: () => ThemeController.instance.toggleTheme(),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: SettingsController.instance,
          builder: (context, _) {
            return LayoutBuilder(
              builder: (context, outerConstraints) {
                final isCompactWidth =
                    outerConstraints.maxWidth < Breakpoints.mobile;
                return ResponsiveContainer(
                  padding: EdgeInsets.symmetric(
                    horizontal: isCompactWidth ? 14 : tokens.spaceXl,
                    vertical: isCompactWidth ? tokens.spaceMd : 18,
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final salesReport = _salesReport;
                      final hasSalesAlert =
                          SettingsController.instance.enableSupermarketDeals &&
                              salesReport != null &&
                              salesReport.hasMatches;
                      final stage =
                          SettingsController.instance.startingPathStage;
                      final showStartingPathBanner =
                          stage != StartingPathStage.completed;
                      final textScale = MediaQuery.textScalerOf(context).scale(1.0);
                      final double baseMinHeight = hasSalesAlert
                          ? (showStartingPathBanner ? 590.0 : 560.0)
                          : (showStartingPathBanner ? 470.0 : 450.0);
                      final minViewportHeight = baseMinHeight *
                          (textScale > 1.25 ? textScale * 0.9 : 1.0);
                      final canFitInViewport =
                          constraints.maxHeight >= minViewportHeight;

                      if (canFitInViewport) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildHeroHeader(context, isCompactWidth: isCompactWidth),
                            if (showStartingPathBanner) ...[
                              SizedBox(height: tokens.spaceSm),
                              _buildStartingPathBanner(
                                context,
                                stage: stage,
                                hasIngredients: hasIngredients,
                                isCompactWidth: isCompactWidth,
                              ),
                            ],
                            if (hasSalesAlert) ...[
                              SizedBox(height: tokens.spaceSm),
                              SalesAlertBanner(
                                report: salesReport,
                                compact: true,
                                onTapViewDeals: () => _pushAndRefresh(
                                  const SupermarketDealsScreen(),
                                ),
                              ),
                            ],
                            SizedBox(
                              height: isCompactWidth ? 10 : 14,
                            ),
                            Expanded(
                              child: _buildDynamicPanelGrid(
                                context,
                                isCompactWidth: isCompactWidth,
                                hasIngredients: hasIngredients,
                                startingPathStage: stage,
                                useExpandedRows: true,
                              ),
                            ),
                          ],
                        );
                      }

                      return SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildHeroHeader(context, isCompactWidth: isCompactWidth),
                            if (showStartingPathBanner) ...[
                              SizedBox(height: tokens.spaceSm),
                              _buildStartingPathBanner(
                                context,
                                stage: stage,
                                hasIngredients: hasIngredients,
                                isCompactWidth: isCompactWidth,
                              ),
                            ],
                            if (hasSalesAlert) ...[
                              SizedBox(height: tokens.spaceSm + 2),
                              SalesAlertBanner(
                                report: salesReport,
                                compact: true,
                                onTapViewDeals: () => _pushAndRefresh(
                                  const SupermarketDealsScreen(),
                                ),
                              ),
                            ],
                            SizedBox(height: tokens.spaceMd),
                            _buildDynamicPanelGrid(
                              context,
                              isCompactWidth: isCompactWidth,
                              hasIngredients: hasIngredients,
                              startingPathStage: stage,
                              useExpandedRows: false,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeroHeader(
    BuildContext context, {
    required bool isCompactWidth,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Bienvenido a Food Friend',
            style: (isCompactWidth
                    ? theme.textTheme.titleLarge
                    : theme.textTheme.headlineSmall)
                ?.copyWith(
              fontWeight: FontWeight.bold,
              color: colorScheme.onSurface,
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          'Tu asistente de cocina, compras y nutrición en Guatemala.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildStartingPathBanner(
    BuildContext context, {
    required StartingPathStage stage,
    required bool hasIngredients,
    required bool isCompactWidth,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final tokens = context.tokens;

    final isAddStep = stage == StartingPathStage.addIngredients;
    final title = isAddStep
        ? 'Paso 1 de 2: Agrega tus ingredientes'
        : 'Paso 2 de 2: Elige qué cocinar hoy';
    final subtitle = isAddStep
        ? 'Usa «Agregar ingredientes» o revisa «Ingredientes disponibles».'
        : 'Toca «¿Qué cocino hoy?» para ver recetas y ahorro.';

    return Container(
      key: const ValueKey('starting_path_banner'),
      padding: EdgeInsets.symmetric(
        horizontal: isCompactWidth ? 10 : 12,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: colorScheme.primaryContainer.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(tokens.radiusMd),
        border: Border.all(
          color: colorScheme.primary.withValues(alpha: 0.45),
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: colorScheme.primary,
              borderRadius: BorderRadius.circular(9),
            ),
            child: AppSvgIcon(
              assetName: isAddStep ? 'sparkles' : 'restaurant',
              size: 16,
              color: colorScheme.onPrimary,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    height: 1.2,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (isAddStep && hasIngredients)
            TextButton(
              key: const ValueKey('starting_path_next_button'),
              onPressed: () =>
                  SettingsController.instance.advanceStartingPathToCook(),
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
                tapTargetSize: MaterialTapTargetSize.padded,
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              child: const Text('Siguiente'),
            ),
          IconButton(
            key: const ValueKey('dismiss_starting_path_button'),
            tooltip: 'Omitir guía',
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            padding: EdgeInsets.zero,
            icon: AppSvgIcon(
              assetName: 'close',
              size: 18,
              color: colorScheme.onSurfaceVariant,
            ),
            onPressed: () =>
                SettingsController.instance.completeStartingPathHighlight(),
          ),
        ],
      ),
    );
  }

  Widget _buildDynamicPanelGrid(
    BuildContext context, {
    required bool isCompactWidth,
    required bool hasIngredients,
    required StartingPathStage startingPathStage,
    required bool useExpandedRows,
  }) {
    final tokens = context.tokens;
    final gap = isCompactWidth ? 10.0 : tokens.spaceLg;
    final settings = SettingsController.instance;
    final hideRecipeManagement = !settings.enableRecipeManagement;
    final hideNutritionTips = !settings.enableNutritionAndGoals;

    final highlightAddStep =
        startingPathStage == StartingPathStage.addIngredients;
    final highlightCookStep = startingPathStage == StartingPathStage.cook;
    final isGuideActive = highlightAddStep || highlightCookStep;

    // Dynamic vertical proportions:
    // - No ingredients: emphasize Ingredients & Shopping List.
    // - Has ingredients: emphasize Recipe Suggestions ("¿Qué cocino hoy?").
    final int ingredientsRowFlex = hasIngredients ? 3 : 5;
    final int recipesRowFlex = hasIngredients ? 6 : 3;
    final int bottomRowFlex = hasIngredients ? 3 : 4;

    final int shoppingHorizontalFlex = hasIngredients ? 48 : 62;
    final int nutritionHorizontalFlex = hasIngredients ? 52 : 38;

    Widget buildRow({
      required int rowFlex,
      required double fallbackHeight,
      required Widget left,
      required int leftFlex,
      Widget? right,
      required int rightFlex,
    }) {
      final Widget rowContent = right == null
          ? left
          : Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(flex: leftFlex, child: left),
                SizedBox(width: gap),
                Expanded(flex: rightFlex, child: right),
              ],
            );

      if (useExpandedRows) {
        return Expanded(flex: rowFlex, child: rowContent);
      }
      return SizedBox(height: fallbackHeight, child: rowContent);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        buildRow(
          rowFlex: ingredientsRowFlex,
          fallbackHeight: hasIngredients ? 132 : 185,
          leftFlex: 62,
          rightFlex: 38,
          left: _buildActionPanel(
            panelKey: const ValueKey('home_panel_available_ingredients'),
            context: context,
            iconName: 'restaurant',
            title: 'Ingredientes disponibles',
            description:
                'Gestiona tu despensa y elige qué ingredientes usar hoy.',
            onTap: () => _openAddIngredientsOption(
              const ShoppingListScreen(initialTab: 0),
            ),
            isPrimary: highlightAddStep || (!isGuideActive && !hasIngredients),
            isGuideSpotlight: highlightAddStep,
            isDimmed: highlightCookStep,
          ),
          right: _buildActionPanel(
            panelKey: const ValueKey('home_panel_add_ingredients'),
            context: context,
            iconName: 'plus',
            title: 'Agregar ingredientes',
            description: 'Busca, explora o escanea.',
            onTap: () => _openAddIngredientsOption(const AddIngredientScreen()),
            isPrimary: highlightAddStep,
            isGuideSpotlight: highlightAddStep,
            isDimmed: highlightCookStep,
            isCompact: true,
          ),
        ),
        SizedBox(height: gap),
        buildRow(
          rowFlex: recipesRowFlex,
          fallbackHeight: hasIngredients ? 210 : 132,
          leftFlex: 62,
          rightFlex: 38,
          left: _buildActionPanel(
            panelKey: const ValueKey('home_panel_cook_today'),
            context: context,
            iconName: 'restaurant',
            title: '¿Qué cocino hoy?',
            description: hasIngredients
                ? 'Descubre recetas saludables con los ingredientes que ya tienes en casa.'
                : 'Explora recetas saludables y variadas para planificar tu comida.',
            onTap: () => _openRecipeSuggestions(context),
            isPrimary: highlightCookStep || (!isGuideActive && hasIngredients),
            isGuideSpotlight: highlightCookStep,
            isDimmed: highlightAddStep,
          ),
          right: hideRecipeManagement
              ? null
              : _buildActionPanel(
                  panelKey: const ValueKey('home_panel_recipe_management'),
                  context: context,
                  iconName: 'heart',
                  title: 'Gestión de recetas',
                  description: 'Historial y favoritas.',
                  onTap: () => _pushAndRefresh(const RecipeManagementScreen()),
                  isDimmed: isGuideActive,
                  isCompact: true,
                ),
        ),
        SizedBox(height: gap),
        buildRow(
          rowFlex: bottomRowFlex,
          fallbackHeight: hasIngredients ? 132 : 165,
          leftFlex: shoppingHorizontalFlex,
          rightFlex: nutritionHorizontalFlex,
          left: _buildActionPanel(
            panelKey: const ValueKey('home_panel_shopping_list'),
            context: context,
            iconName: 'shopping_cart',
            title: 'Lista de compras',
            description: 'Organiza lo que necesitas comprar en el súper.',
            onTap: () => _pushAndRefresh(
              const ShoppingListScreen(initialTab: 1),
            ),
            isSecondaryHighlight: !isGuideActive && !hasIngredients,
            isDimmed: isGuideActive,
            isCompact: !hideNutritionTips && hasIngredients,
          ),
          right: hideNutritionTips
              ? null
              : _buildActionPanel(
                  panelKey: const ValueKey('home_panel_nutrition_tips'),
                  context: context,
                  iconName: 'nutrition',
                  title: 'Consejos de Nutrición',
                  description: _nutritionCardDescription(),
                  onTap: () => _pushAndRefresh(const NutritionTipsScreen()),
                  isDimmed: isGuideActive,
                  isCompact: !hasIngredients,
                ),
        ),
      ],
    );
  }

  Widget _buildActionPanel({
    Key? panelKey,
    required BuildContext context,
    required String iconName,
    required String title,
    required String description,
    required VoidCallback onTap,
    bool isPrimary = false,
    bool isSecondaryHighlight = false,
    bool isGuideSpotlight = false,
    bool isDimmed = false,
    bool isCompact = false,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final tokens = context.tokens;

    final Color cardColor;
    final Color iconBgColor;
    final Color iconColor;
    final Color borderColor;
    final double borderWidth;

    if (isPrimary) {
      cardColor = colorScheme.primaryContainer.withValues(
        alpha: isGuideSpotlight ? 0.58 : 0.45,
      );
      iconBgColor = colorScheme.primary;
      iconColor = colorScheme.onPrimary;
      borderColor = isGuideSpotlight
          ? colorScheme.primary
          : colorScheme.primary.withValues(alpha: 0.45);
      borderWidth = isGuideSpotlight ? 2.0 : 1.5;
    } else if (isSecondaryHighlight) {
      cardColor = colorScheme.secondaryContainer.withValues(alpha: 0.45);
      iconBgColor = colorScheme.secondaryContainer;
      iconColor = colorScheme.onSecondaryContainer;
      borderColor = colorScheme.secondary.withValues(alpha: 0.4);
      borderWidth = 1.0;
    } else {
      cardColor = colorScheme.surfaceContainerLow;
      iconBgColor = colorScheme.surfaceContainerHighest;
      iconColor = colorScheme.primary;
      borderColor = tokens.subtleCardBorder;
      borderWidth = 1.0;
    }

    return AnimatedOpacity(
      duration: AppMotion.duration(context, AppMotion.fast),
      opacity: isDimmed ? 0.56 : 1.0,
      child: Semantics(
        button: true,
        label: '$title. $description',
        excludeSemantics: true,
        child: Card(
          key: panelKey,
          margin: EdgeInsets.zero,
          elevation: isGuideSpotlight ? 3 : (isPrimary ? 2 : 0),
          clipBehavior: Clip.antiAlias,
          color: cardColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(tokens.radiusLg),
            side: BorderSide(color: borderColor, width: borderWidth),
          ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(tokens.radiusLg),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final tightHeight = constraints.maxHeight < 148;
              final tightWidth = constraints.maxWidth < 155;
              final padding =
                  (tightHeight || tightWidth) ? tokens.spaceMd : tokens.spaceLg;
              final iconSize = (tightHeight || isCompact) ? 18.0 : 22.0;
              final iconBoxPad = (tightHeight || isCompact) ? 7.0 : 10.0;

              final titleStyle = (isCompact || tightWidth)
                  ? theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      height: 1.15,
                    )
                  : theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      height: 1.2,
                    );

              final showDescription = constraints.maxHeight >= 104;

              return Padding(
                padding: EdgeInsets.all(padding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AnimatedContainer(
                          duration: AppMotion.duration(context),
                          padding: EdgeInsets.all(iconBoxPad),
                          decoration: BoxDecoration(
                            color: iconBgColor,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: AppSvgIcon(
                            assetName: iconName,
                            size: iconSize,
                            color: iconColor,
                          ),
                        ),
                        AppSvgIcon(
                          assetName: 'arrow_forward',
                          size: 18,
                          color: isPrimary
                              ? colorScheme.primary
                              : colorScheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              title,
                              style: titleStyle,
                              maxLines: constraints.maxHeight < 92 ? 1 : 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (showDescription) ...[
                            SizedBox(height: tightHeight ? 2 : tokens.spaceXs),
                            Flexible(
                              child: Text(
                                description,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                  height: 1.2,
                                ),
                                maxLines: tightHeight || isCompact ? 2 : 3,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
      ),
    );
  }
}
