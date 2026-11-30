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
import '../../ingredients/presentation/add_ingredient_screen.dart';
import '../../nutrition/data/health_goal_storage_service.dart';
import '../../nutrition/domain/health_goal.dart';
import '../../recipes/data/external_recipe_service.dart';
import '../../recipes/data/recipe_history_service.dart';
import '../../recipes/domain/recipe_history_record.dart';
import '../../recipes/presentation/recipe_suggestions_screen.dart';
import '../../sales/data/sales_matcher_service.dart';
import '../../sales/data/sales_service.dart';
import '../../sales/presentation/supermarket_deals_screen.dart';
import '../../sales/presentation/widgets/sales_alert_banner.dart';
import '../data/shopping_list_storage_service.dart';
import '../data/shopping_suggestion_service.dart';
import '../domain/shopping_suggestion.dart';
import 'widgets/smart_shopping_suggestions_section.dart';

/// Screen presenting the user's available home ingredients ("Mis ingredientes")
/// and dedicated shopping list ("Lista de compras") in two independent tabs.
class ShoppingListScreen extends StatefulWidget {
  const ShoppingListScreen({
    super.key,
    this.storageService,
    this.shoppingListService,
    this.externalRecipeService,
    this.historyService,
    this.healthGoalStorageService,
    this.suggestionService,
    this.salesService,
    this.salesMatcherService,
    this.initialTab = 0,
  });

  /// Optional storage service for available home ingredients.
  final IngredientStorageService? storageService;

  /// Optional storage service for the dedicated shopping list.
  final ShoppingListStorageService? shoppingListService;

  /// Optional external recipe service for testing or custom proxy routing.
  final ExternalRecipeService? externalRecipeService;

  /// Optional recipe history service for computing smart shopping suggestions.
  final RecipeHistoryService? historyService;

  /// Optional health-goal storage service for computing goal-aligned suggestions.
  final HealthGoalStorageService? healthGoalStorageService;

  /// Optional smart shopping suggestion engine for testing.
  final ShoppingSuggestionService? suggestionService;

  /// Optional sales service for testing supermarket offers.
  final SalesService? salesService;

  /// Optional sales matcher service for testing supermarket offer matching.
  final SalesMatcherService? salesMatcherService;

  /// Initial tab index: 0 = Mis ingredientes, 1 = Por comprar.
  final int initialTab;

  @override
  State<ShoppingListScreen> createState() => _ShoppingListScreenState();
}

class _ShoppingListScreenState extends State<ShoppingListScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  late final IngredientStorageService _storageService;
  late final ShoppingListStorageService _shoppingListService;
  late final RecipeHistoryService _historyService;
  late final HealthGoalStorageService _healthGoalStorageService;
  late final ShoppingSuggestionService _suggestionService;
  late final SalesService _salesService;
  late final SalesMatcherService _salesMatcherService;

  List<Ingredient> _ingredients = [];
  List<Ingredient> _shoppingListItems = [];
  List<ShoppingSuggestion> _suggestions = [];
  ShoppingSuggestionsContext? _suggestionsContext;
  SalesMatchReport? _salesReport;
  final Set<String> _selectedIngredientNames = {};
  bool _isLoading = true;
  int _activeTabIndex = 0;

  @override
  void initState() {
    super.initState();
    _storageService = widget.storageService ?? IngredientStorageService();
    _shoppingListService = widget.shoppingListService ??
        ShoppingListStorageService(pantryStorageService: _storageService);
    _historyService = widget.historyService ??
        RecipeHistoryService(ingredientStorageService: _storageService);
    _healthGoalStorageService =
        widget.healthGoalStorageService ?? HealthGoalStorageService();
    _suggestionService = widget.suggestionService ??
        ShoppingSuggestionService(
          ingredientStorageService: _storageService,
          shoppingListService: _shoppingListService,
          historyService: _historyService,
          healthGoalStorageService: _healthGoalStorageService,
        );
    _salesService = widget.salesService ?? SalesService();
    _salesMatcherService = widget.salesMatcherService ??
        SalesMatcherService(
          salesService: _salesService,
          ingredientStorageService: _storageService,
          shoppingListService: _shoppingListService,
          historyService: _historyService,
        );
    _activeTabIndex = widget.initialTab.clamp(0, 1);
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: _activeTabIndex,
    );
    _tabController.addListener(_onTabChanged);
    SettingsController.instance.addListener(_onSettingsChanged);
    _loadIngredients();
  }

  void _onSettingsChanged() {
    if (!mounted) return;
    _loadIngredients();
  }

  @override
  void dispose() {
    SettingsController.instance.removeListener(_onSettingsChanged);
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    super.dispose();
  }

  void _onTabChanged() {
    if (_tabController.index != _activeTabIndex) {
      setState(() {
        _activeTabIndex = _tabController.index;
      });
    }
  }

  Future<void> _loadIngredients() async {
    setState(() {
      _isLoading = true;
    });

    await SettingsController.instance.load();
    final settings = SettingsController.instance;

    final results = await Future.wait<dynamic>([
      _storageService.getIngredients(),
      _shoppingListService.getIngredients(),
      if (settings.enableSmartShoppingSuggestions ||
          settings.enableSupermarketDeals)
        _suggestionService.loadContext(
          includeHistory: settings.enableRecipeManagement,
          includeHealthGoals: settings.enableNutritionAndGoals,
        )
      else
        Future<ShoppingSuggestionsContext?>.value(null),
      if (settings.enableSupermarketDeals)
        _salesMatcherService.loadAndMatch(
          includeHistory: settings.enableRecipeManagement,
        )
      else
        Future<SalesMatchReport?>.value(null),
    ]);

    final items = results[0] as List<Ingredient>;
    final toBuy = results[1] as List<Ingredient>;
    final contextSnapshot = results[2] as ShoppingSuggestionsContext?;
    final salesReport = results[3] as SalesMatchReport?;

    if (mounted) {
      setState(() {
        _ingredients = items;
        _shoppingListItems = toBuy;
        _suggestionsContext = contextSnapshot;
        _salesReport = salesReport;
        _suggestions = _computeSuggestions(items, toBuy, contextSnapshot);
        // Default newly loaded available ingredients to selected
        for (final item in items) {
          _selectedIngredientNames.add(item.name);
        }
        // Remove items that no longer exist
        final currentNames = items.map((i) => i.name).toSet();
        _selectedIngredientNames.retainWhere(currentNames.contains);
        _isLoading = false;
      });
    }
  }

  List<ShoppingSuggestion> _computeSuggestions(
    List<Ingredient> pantry,
    List<Ingredient> shoppingList,
    ShoppingSuggestionsContext? contextSnapshot,
  ) {
    final settings = SettingsController.instance;
    if (!settings.enableSmartShoppingSuggestions || contextSnapshot == null) {
      return const <ShoppingSuggestion>[];
    }
    return _suggestionService.generateSuggestions(
      pantryIngredients: pantry,
      shoppingListIngredients: shoppingList,
      recipes: contextSnapshot.recipes,
      history: settings.enableRecipeManagement
          ? contextSnapshot.history
          : const <String, RecipeHistoryRecord>{},
      activeHealthGoals: settings.enableNutritionAndGoals
          ? contextSnapshot.activeHealthGoals
          : const <HealthGoal>{},
      nutritionReport: settings.enableNutritionAndGoals
          ? contextSnapshot.nutritionReport
          : null,
    );
  }

  void _recomputeSuggestions() {
    final settings = SettingsController.instance;
    _suggestions = _computeSuggestions(
      _ingredients,
      _shoppingListItems,
      _suggestionsContext,
    );
    final currentSales = _salesReport;
    final contextSnapshot = _suggestionsContext;
    if (!settings.enableSupermarketDeals) {
      _salesReport = null;
      return;
    }
    if (currentSales != null && contextSnapshot != null) {
      _salesReport = _salesMatcherService.matchDeals(
        deals: currentSales.allDeals.map((d) => d.deal).toList(),
        pantryIngredients: _ingredients,
        shoppingListIngredients: _shoppingListItems,
        recipes: settings.enableRecipeManagement
            ? contextSnapshot.recipes
            : const [],
        history: settings.enableRecipeManagement
            ? contextSnapshot.history
            : const <String, RecipeHistoryRecord>{},
        favoriteSupermarketId: currentSales.favoriteSupermarketId,
      );
    }
  }

  Future<void> _openSupermarketDeals() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SupermarketDealsScreen(
          salesService: _salesService,
          salesMatcherService: _salesMatcherService,
          shoppingListService: _shoppingListService,
        ),
      ),
    );
    if (mounted) {
      await _loadIngredients();
    }
  }

  Future<void> _openAddIngredientScreen() async {
    await AddIngredientScreen.navigate(
      context,
      storageService: _storageService,
    );
    if (mounted) {
      await _loadIngredients();
    }
  }

  Future<void> _openAddShoppingItemScreen() async {
    await AddIngredientScreen.navigate(
      context,
      storageService: _shoppingListService,
      isShoppingList: true,
    );
    if (mounted) {
      await _loadIngredients();
    }
  }

  Future<void> _clearAllData() async {
    if (_activeTabIndex == 0) {
      await _storageService.clearIngredients();
      if (!mounted) return;
      _selectedIngredientNames.clear();
      await _loadIngredients();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Datos borrados'),
          duration: Duration(seconds: 2),
        ),
      );
    } else {
      await _shoppingListService.clearIngredients();
      if (!mounted) return;
      await _loadIngredients();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lista de compras vaciada'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _confirmClearAllData() async {
    final isPantryTab = _activeTabIndex == 0;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        final colorScheme = Theme.of(context).colorScheme;
        return AlertDialog(
          title: Text(
            isPantryTab
                ? '¿Borrar todos los ingredientes?'
                : '¿Vaciar lista de compras?',
          ),
          content: Text(
            isPantryTab
                ? 'Esta acción eliminará todos los ingredientes disponibles guardados. ¿Deseas continuar?'
                : 'Esta acción eliminará todos los productos de tu lista de compras. Tus ingredientes disponibles no se verán afectados.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: colorScheme.error,
                foregroundColor: colorScheme.onError,
              ),
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(isPantryTab ? 'Borrar todo' : 'Vaciar lista'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await _clearAllData();
    }
  }

  Future<void> _removeIngredient(String name) async {
    final updated = await _storageService.removeIngredient(name);

    if (mounted) {
      setState(() {
        _ingredients = updated;
        _selectedIngredientNames.remove(name);
        _recomputeSuggestions();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Ingrediente "$name" eliminado'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _markItemAsBought(Ingredient item) async {
    final result = await _shoppingListService.markAsBought(item.name);

    if (mounted) {
      setState(() {
        _shoppingListItems = result.shoppingList;
        _ingredients = result.availableIngredients;
        // Make the bought ingredient immediately selected for recipe matching
        final currentNames = result.availableIngredients.map((i) => i.name).toSet();
        for (final available in result.availableIngredients) {
          if (StringNormalizer.areEquivalent(available.name, item.name)) {
            _selectedIngredientNames.add(available.name);
          }
        }
        _selectedIngredientNames.retainWhere(currentNames.contains);
        _recomputeSuggestions();
      });

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text('"${item.name}" movido a Mis ingredientes'),
            duration: const Duration(seconds: 2),
          ),
        );
    }
  }

  Future<void> _dismissShoppingItem(Ingredient item) async {
    final updated = await _shoppingListService.dismissItem(item.name);

    if (mounted) {
      setState(() {
        _shoppingListItems = updated;
        _recomputeSuggestions();
      });

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text('"${item.name}" descartado de la lista de compras'),
            duration: const Duration(seconds: 2),
          ),
        );
    }
  }

  Future<void> _addSuggestedIngredient(String ingredientName) async {
    final updatedShoppingList = await _shoppingListService.addIngredient(
      Ingredient(name: ingredientName),
    );

    if (mounted) {
      setState(() {
        _shoppingListItems = updatedShoppingList;
        _recomputeSuggestions();
      });

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text('"$ingredientName" agregado a tu lista de compras'),
            duration: const Duration(seconds: 2),
          ),
        );
    }
  }

  void _toggleSelectAll() {
    setState(() {
      if (_selectedIngredientNames.length == _ingredients.length) {
        _selectedIngredientNames.clear();
      } else {
        _selectedIngredientNames.addAll(_ingredients.map((i) => i.name));
      }
    });
  }

  void _toggleIngredientSelection(String name) {
    setState(() {
      if (_selectedIngredientNames.contains(name)) {
        _selectedIngredientNames.remove(name);
      } else {
        _selectedIngredientNames.add(name);
      }
    });
  }

  Future<void> _openRecipeSuggestions() async {
    if (_selectedIngredientNames.isEmpty) return;
    await RecipeSuggestionsScreen.navigate(
      context,
      selectedIngredientNames: _selectedIngredientNames.toList(),
      externalService: widget.externalRecipeService,
      ingredientStorageService: _storageService,
      shoppingListService: _shoppingListService,
      openedFromIngredientList: true,
    );
    if (mounted) {
      await _loadIngredients();
    }
  }

  void _handleAdaptiveNavSelect(AppDestination target) {
    if (target == AppDestination.availableIngredients) {
      _tabController.animateTo(0);
      return;
    }
    if (target == AppDestination.shoppingList) {
      _tabController.animateTo(1);
      return;
    }
    navigateToAppDestination(
      context,
      target,
      currentDestination: _activeTabIndex == 0
          ? AppDestination.availableIngredients
          : AppDestination.shoppingList,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final isPantryTab = _activeTabIndex == 0;
    final currentDest = isPantryTab
        ? AppDestination.availableIngredients
        : AppDestination.shoppingList;

    return AdaptiveAppScaffold(
      currentDestination: currentDest,
      showBottomNavigation: true,
      onDestinationSelected: _handleAdaptiveNavSelect,
      appBar: AppBar(
        leadingWidth: appBarLeadingWidth(context),
        leading: const AppBarLeading(),
        title: Text(
          isPantryTab ? 'Ingredientes disponibles' : 'Lista de compras',
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: isPantryTab
                ? 'Borrar todos los ingredientes'
                : 'Vaciar lista de compras',
            icon: AppSvgIcon(
              assetName: 'delete',
              size: 22,
              color: colorScheme.onSurface,
            ),
            onPressed: _confirmClearAllData,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppSvgIcon(assetName: 'restaurant', size: 18),
                  SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Mis ingredientes',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppSvgIcon(assetName: 'shopping_cart', size: 18),
                  SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Por comprar',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: _buildFloatingActionButton(colorScheme, isPantryTab),
      body: SafeArea(
        child: ResponsiveContainer(
          padding: EdgeInsets.symmetric(
            horizontal: tokens.spaceLg,
            vertical: tokens.spaceLg,
          ),
          child: AnimatedSwitcher(
            duration: AppMotion.duration(context, AppMotion.fast),
            child: _isLoading
                ? const Center(
                    key: ValueKey('shopping_loading'),
                    child: CircularProgressIndicator(),
                  )
                : TabBarView(
                    key: const ValueKey('shopping_tabs'),
                    controller: _tabController,
                    children: [
                      _ingredients.isEmpty
                          ? _buildEmptyState(context)
                          : _buildIngredientsView(context),
                      _shoppingListItems.isEmpty
                          ? (_suggestions.isEmpty
                              ? _buildShoppingEmptyState(context)
                              : _buildShoppingEmptyWithSuggestionsState(context))
                          : _buildShoppingListView(context),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget? _buildFloatingActionButton(ColorScheme colorScheme, bool isPantryTab) {
    if (_isLoading) return null;
    if (isPantryTab && _ingredients.isEmpty) {
      return FloatingActionButton.extended(
        onPressed: _openAddIngredientScreen,
        icon: AppSvgIcon(
          assetName: 'plus',
          size: 20,
          color: colorScheme.onPrimaryContainer,
        ),
        label: const Text('Agregar ingrediente'),
      );
    }
    if (!isPantryTab && _shoppingListItems.isEmpty) {
      return FloatingActionButton.extended(
        onPressed: _openAddShoppingItemScreen,
        icon: AppSvgIcon(
          assetName: 'plus',
          size: 20,
          color: colorScheme.onPrimaryContainer,
        ),
        label: const Text('Agregar producto'),
      );
    }
    return null;
  }

  Widget _buildEmptyState(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final tokens = context.tokens;

    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(tokens.spaceXl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: EdgeInsets.all(tokens.spaceXl),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                  shape: BoxShape.circle,
                ),
                child: AppSvgIcon(
                  assetName: 'shopping_cart',
                  size: 64,
                  color: colorScheme.primary,
                ),
              ),
              SizedBox(height: tokens.spaceXl),
              Semantics(
                header: true,
                child: Text(
                  'No tienes ingredientes guardados',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              SizedBox(height: tokens.spaceSm),
              Text(
                'Agrega los ingredientes que tienes disponibles en casa.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: tokens.spaceXl),
              FilledButton.icon(
                onPressed: _openAddIngredientScreen,
                icon: AppSvgIcon(
                  assetName: 'plus',
                  size: 18,
                  color: colorScheme.onPrimary,
                ),
                label: const Text('Agregar ingrediente'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildShoppingEmptyState(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final tokens = context.tokens;

    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(tokens.spaceXl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: EdgeInsets.all(tokens.spaceXl),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                  shape: BoxShape.circle,
                ),
                child: AppSvgIcon(
                  assetName: 'shopping_cart',
                  size: 64,
                  color: colorScheme.primary,
                ),
              ),
              SizedBox(height: tokens.spaceXl),
              Semantics(
                header: true,
                child: Text(
                  'Tu lista de compras está vacía',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              SizedBox(height: tokens.spaceSm),
              Text(
                'Agrega los ingredientes que necesitas comprar en el supermercado.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: tokens.spaceXl),
              FilledButton.icon(
                onPressed: _openAddShoppingItemScreen,
                icon: AppSvgIcon(
                  assetName: 'plus',
                  size: 18,
                  color: colorScheme.onPrimary,
                ),
                label: const Text('Agregar a lista de compras'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildShoppingEmptyWithSuggestionsState(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final tokens = context.tokens;
    final settings = SettingsController.instance;
    final salesReport = settings.enableSupermarketDeals ? _salesReport : null;

    return ListView(
      children: [
        if (salesReport != null && salesReport.hasMatches) ...[
          SalesAlertBanner(
            report: salesReport,
            onTapViewDeals: _openSupermarketDeals,
          ),
          SizedBox(height: tokens.spaceLg),
        ],
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Container(
                  padding: EdgeInsets.all(tokens.spaceLg),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                    shape: BoxShape.circle,
                  ),
                  child: AppSvgIcon(
                    assetName: 'shopping_cart',
                    size: 40,
                    color: colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 14),
                Semantics(
                  header: true,
                  child: Text(
                    'Tu lista de compras está vacía',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Agrega los ingredientes que necesitas comprar en el supermercado.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: tokens.spaceLg),
                FilledButton.icon(
                  onPressed: _openAddShoppingItemScreen,
                  icon: AppSvgIcon(
                    assetName: 'plus',
                    size: 18,
                    color: colorScheme.onPrimary,
                  ),
                  label: const Text('Agregar a lista de compras'),
                ),
              ],
            ),
          ),
        ),
        if (settings.enableSmartShoppingSuggestions) ...[
          const SizedBox(height: 20),
          SmartShoppingSuggestionsSection(
            suggestions: _suggestions,
            onAddIngredient: _addSuggestedIngredient,
          ),
        ],
        const SizedBox(height: 80),
      ],
    );
  }

  Widget _buildIngredientsView(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final tokens = context.tokens;

    final allSelected = _ingredients.isNotEmpty &&
        _selectedIngredientNames.length == _ingredients.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final isCompact = constraints.maxWidth < 740;
            if (isCompact) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            'Ingredientes disponibles (${_ingredients.length})',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _openAddIngredientScreen,
                        icon: AppSvgIcon(
                          assetName: 'plus',
                          size: 16,
                          color: colorScheme.primary,
                        ),
                        label: const Text('Nuevo'),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '${_selectedIngredientNames.length} de ${_ingredients.length} seleccionados',
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      SizedBox(width: tokens.spaceSm),
                      TextButton(
                        onPressed: _toggleSelectAll,
                        child: Text(
                          allSelected
                              ? 'Deseleccionar todos'
                              : 'Seleccionar todos',
                        ),
                      ),
                    ],
                  ),
                ],
              );
            }

            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Flexible(
                    child: Semantics(
                      header: true,
                      child: Text(
                        'Ingredientes disponibles (${_ingredients.length})',
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: tokens.spaceMd),
                  Flexible(
                    child: Text(
                      '• ${_selectedIngredientNames.length} de ${_ingredients.length} seleccionados',
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: _toggleSelectAll,
                    child: Text(
                      allSelected ? 'Deseleccionar todos' : 'Seleccionar todos',
                    ),
                  ),
                  SizedBox(width: tokens.spaceXs),
                  TextButton.icon(
                    onPressed: _openAddIngredientScreen,
                    icon: AppSvgIcon(
                      assetName: 'plus',
                      size: 16,
                      color: colorScheme.primary,
                    ),
                    label: const Text('Nuevo'),
                  ),
                ],
              ),
            );
          },
        ),
        Expanded(
          child: CustomScrollView(
            slivers: [
              SliverAdaptiveCardGrid(
                itemCount: _ingredients.length,
                spacing: tokens.spaceSm,
                itemBuilder: (context, index) =>
                    _buildIngredientCard(context, _ingredients[index]),
              ),
            ],
          ),
        ),
        if (_selectedIngredientNames.isNotEmpty) ...[
          SizedBox(height: tokens.spaceMd),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _openRecipeSuggestions,
              icon: AppSvgIcon(
                assetName: 'restaurant',
                size: 20,
                color: colorScheme.onPrimary,
              ),
              label: const Text('Buscar recetas'),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildShoppingListView(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final tokens = context.tokens;
    final settings = SettingsController.instance;
    final salesReport = settings.enableSupermarketDeals ? _salesReport : null;

    return CustomScrollView(
      slivers: [
        if (salesReport != null && salesReport.hasMatches) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(bottom: tokens.spaceMd + 2),
              child: SalesAlertBanner(
                report: salesReport,
                onTapViewDeals: _openSupermarketDeals,
              ),
            ),
          ),
        ],
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 10, top: 2),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      'Por comprar (${_shoppingListItems.length})',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: _openAddShoppingItemScreen,
                  icon: AppSvgIcon(
                    assetName: 'plus',
                    size: 16,
                    color: colorScheme.primary,
                  ),
                  label: const Text('Nuevo'),
                ),
              ],
            ),
          ),
        ),
        SliverAdaptiveCardGrid(
          itemCount: _shoppingListItems.length,
          spacing: tokens.spaceSm,
          itemBuilder: (context, index) =>
              _buildShoppingListItemCard(context, _shoppingListItems[index]),
        ),
        if (settings.enableSmartShoppingSuggestions && _suggestions.isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 20),
              child: SmartShoppingSuggestionsSection(
                suggestions: _suggestions,
                onAddIngredient: _addSuggestedIngredient,
              ),
            ),
          ),
        if (settings.enableSupermarketDeals &&
            salesReport != null &&
            !salesReport.hasMatches)
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(top: tokens.spaceLg),
              child: OutlinedButton.icon(
                onPressed: _openSupermarketDeals,
                icon: AppSvgIcon(
                  assetName: 'store',
                  size: 18,
                  color: colorScheme.primary,
                ),
                label: const Text('Explorar ofertas del supermercado'),
              ),
            ),
          ),
        SliverToBoxAdapter(child: SizedBox(height: tokens.spaceLg)),
      ],
    );
  }

  List<String> _formatItemDetails(Ingredient item) {
    final details = <String>[];
    if (item.formattedAmount != null) {
      details.add(item.formattedAmount!);
    }
    if (item.brand != null && item.brand!.isNotEmpty) {
      details.add(item.brand!);
    }
    return details;
  }

  Widget _buildIngredientCard(BuildContext context, Ingredient item) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final tokens = context.tokens;
    final isSelected = _selectedIngredientNames.contains(item.name);
    final details = _formatItemDetails(item);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              checked: isSelected,
              label: details.isEmpty
                  ? item.name
                  : '${item.name}, ${details.join(', ')}',
              excludeSemantics: true,
              child: InkWell(
                borderRadius: BorderRadius.horizontal(
                  left: Radius.circular(tokens.radiusLg),
                ),
                onTap: () => _toggleIngredientSelection(item.name),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 4, 8),
                  child: Row(
                    children: [
                      ExcludeSemantics(
                        child: Checkbox(
                          value: isSelected,
                          onChanged: (_) =>
                              _toggleIngredientSelection(item.name),
                        ),
                      ),
                      Container(
                        padding: EdgeInsets.all(tokens.spaceSm),
                        decoration: BoxDecoration(
                          color: colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: AppSvgIcon(
                          assetName: 'restaurant',
                          size: 18,
                          color: colorScheme.onPrimaryContainer,
                        ),
                      ),
                      SizedBox(width: tokens.spaceMd),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              item.name,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (details.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                details.join(' • '),
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: IconButton(
              tooltip: 'Eliminar ingrediente',
              icon: AppSvgIcon(
                assetName: 'delete',
                size: 20,
                color: colorScheme.error,
              ),
              onPressed: () => _removeIngredient(item.name),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShoppingListItemCard(BuildContext context, Ingredient item) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final tokens = context.tokens;
    final details = _formatItemDetails(item);

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: Row(
          children: [
            const SizedBox(width: 4),
            Container(
              padding: EdgeInsets.all(tokens.spaceSm),
              decoration: BoxDecoration(
                color: colorScheme.secondaryContainer,
                borderRadius: BorderRadius.circular(10),
              ),
              child: AppSvgIcon(
                assetName: 'shopping_cart',
                size: 18,
                color: colorScheme.onSecondaryContainer,
              ),
            ),
            SizedBox(width: tokens.spaceMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    item.name,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (details.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      details.join(' • '),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            IconButton.filledTonal(
              tooltip: 'Marcar como comprado',
              onPressed: () => _markItemAsBought(item),
              icon: AppSvgIcon(
                assetName: 'check',
                size: 18,
                color: colorScheme.onSecondaryContainer,
              ),
            ),
            IconButton(
              tooltip: 'Descartar de la lista',
              onPressed: () => _dismissShoppingItem(item),
              icon: AppSvgIcon(
                assetName: 'delete',
                size: 20,
                color: colorScheme.error,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
