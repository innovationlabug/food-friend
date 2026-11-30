import 'package:flutter/material.dart';
import '../../../core/responsive/responsive_layout.dart';
import '../../../core/settings/settings_controller.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/adaptive_app_scaffold.dart';
import '../../../core/widgets/app_navigation_drawer.dart';
import '../../../core/widgets/app_svg_icon.dart';
import '../../shopping_list/presentation/shopping_list_screen.dart';
import '../data/ingredient_catalog.dart';
import '../data/ingredient_storage_service.dart';
import '../data/fridge_vision_service.dart';
import '../data/receipt_parser_service.dart';
import '../domain/category_node.dart';
import '../domain/ingredient.dart';
import 'fridge_scanner_screen.dart';
import 'receipt_scanner_screen.dart';

/// Screen allowing the user to add ingredients via:
/// 1. Real-time text search with auto-suggestions and closest-match fallback (US-2.2).
/// 2. Hierarchical category browsing with at most 3-4 steps (US-2.3).
class AddIngredientScreen extends StatefulWidget {
  const AddIngredientScreen({
    super.key,
    this.storageService,
    this.visionService,
    this.parserService,
    this.initialTab = 0,
    this.openedFromShoppingList = false,
    this.isShoppingList = false,
  });

  /// Storage service used to persist ingredients.
  final IngredientStorageService? storageService;

  /// Optional vision service for fridge scanning.
  final FridgeVisionService? visionService;

  /// Optional parser service for receipt scanning.
  final ReceiptParserService? parserService;

  /// Initial tab index (0 = Buscar, 1 = Categorías).
  final int initialTab;

  /// Whether this screen was opened from the shopping list screen.
  final bool openedFromShoppingList;

  /// Whether additions target the Shopping List ("Lista de Compras") instead of available ingredients.
  final bool isShoppingList;

  /// Helper to navigate to this screen.
  static Future<Ingredient?> navigate(
    BuildContext context, {
    IngredientStorageService? storageService,
    FridgeVisionService? visionService,
    ReceiptParserService? parserService,
    int initialTab = 0,
    bool openedFromShoppingList = true,
    bool isShoppingList = false,
  }) {
    return Navigator.of(context).push<Ingredient>(
      MaterialPageRoute(
        builder: (_) => AddIngredientScreen(
          storageService: storageService,
          visionService: visionService,
          parserService: parserService,
          initialTab: initialTab,
          openedFromShoppingList: openedFromShoppingList,
          isShoppingList: isShoppingList,
        ),
      ),
    );
  }

  @override
  State<AddIngredientScreen> createState() => _AddIngredientScreenState();
}

class _AddIngredientScreenState extends State<AddIngredientScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  late final IngredientStorageService _storageService;
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  List<String> _suggestions = [];
  bool _isSaving = false;
  bool _showEnterTip = false;

  // Category navigation stack for US-2.3
  final List<CategoryNode> _categoryStack = [];

  bool _showPhotoTab() =>
      !widget.isShoppingList && SettingsController.instance.enableAnyAiScanner;

  @override
  void initState() {
    super.initState();
    _storageService = widget.storageService ?? IngredientStorageService();
    final tabCount = _showPhotoTab() ? 3 : 2;
    _tabController = TabController(
      length: tabCount,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, tabCount - 1),
    );
    _searchController.addListener(_onSearchChanged);
    SettingsController.instance.addListener(_onSettingsChanged);
    SettingsController.instance.load();
  }

  void _onSettingsChanged() {
    if (!mounted) return;
    final desiredLength = _showPhotoTab() ? 3 : 2;
    if (_tabController.length != desiredLength) {
      final previousIndex = _tabController.index;
      _tabController.dispose();
      _tabController = TabController(
        length: desiredLength,
        vsync: this,
        initialIndex: previousIndex.clamp(0, desiredLength - 1),
      );
      setState(() {});
    } else {
      setState(() {});
    }
  }

  @override
  void dispose() {
    SettingsController.instance.removeListener(_onSettingsChanged);
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _searchFocusNode.dispose();
    _tabController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final query = _searchController.text;
    if (query.trim().isEmpty) {
      if (_suggestions.isNotEmpty) {
        setState(() {
          _suggestions = [];
        });
      }
      return;
    }

    // Trigger enter tip on the user's first text input
    if (!SettingsController.instance.hasSeenEnterTip && !_showEnterTip) {
      _showEnterTip = true;
      SettingsController.instance.markEnterTipSeen();
    }

    final results = IngredientCatalog.instance.searchSuggestions(query);
    setState(() {
      _suggestions = results;
    });
  }

  Future<void> _selectAndAddIngredient(String ingredientName) async {
    if (_isSaving) return;
    setState(() {
      _isSaving = true;
    });

    final newIngredient = Ingredient(name: ingredientName.trim());
    await _storageService.addIngredient(newIngredient);
    await SettingsController.instance.load();

    if (mounted) {
      _searchController.clear();
      setState(() {
        _suggestions = [];
        _isSaving = false;
        _showEnterTip = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isShoppingList
                ? '"$ingredientName" agregado a la lista de compras'
                : 'Ingrediente "$ingredientName" agregado',
          ),
          duration: const Duration(seconds: 2),
        ),
      );

      if (SettingsController.instance.autoReturnAfterAddingIngredient) {
        _goToIngredientList();
      } else {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted &&
              _tabController.index == 0 &&
              !SettingsController.instance.autoReturnAfterAddingIngredient) {
            _searchFocusNode.requestFocus();
          }
        });
      }
    }
  }

  void _submitTextSearch() {
    final rawInput = _searchController.text.trim();
    if (rawInput.isEmpty) {
      _searchFocusNode.requestFocus();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor escribe el nombre de un ingrediente'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    // Pressing enter auto-adds the first ingredient in the list
    final chosenName = _suggestions.isNotEmpty
        ? _suggestions.first
        : (IngredientCatalog.instance.getClosestMatch(rawInput) ?? rawInput);

    _selectAndAddIngredient(chosenName);
  }

  void _goToIngredientList() {
    if (widget.openedFromShoppingList) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => ShoppingListScreen(
            storageService: widget.isShoppingList ? null : _storageService,
            initialTab: widget.isShoppingList ? 1 : 0,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final tokens = context.tokens;

    return PopScope(
      canPop: _categoryStack.isEmpty,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_tabController.index == 1 && _categoryStack.isNotEmpty) {
          setState(() {
            _categoryStack.removeLast();
          });
        } else {
          Navigator.of(context).pop();
        }
      },
      child: AdaptiveAppScaffold(
        currentDestination:
            widget.isShoppingList ? null : AppDestination.addIngredients,
        settingsSection: SettingsSection.ingredients,
        showBottomNavigation: false,
        appBar: AppBar(
          leadingWidth: appBarLeadingWidth(context),
          leading: const AppBarLeading(),
          title: Text(
            widget.isShoppingList
                ? 'Agregar a lista de compras'
                : 'Agregar ingrediente',
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            TextButton.icon(
              onPressed: _goToIngredientList,
              icon: AppSvgIcon(
                assetName: 'shopping_cart',
                size: 18,
                color: colorScheme.primary,
              ),
              label: const Text('Ver lista'),
            ),
          ],
          bottom: TabBar(
            controller: _tabController,
            tabs: [
              const Tab(
                icon: AppSvgIcon(assetName: 'search', size: 20),
                text: 'Buscar',
              ),
              const Tab(
                icon: AppSvgIcon(assetName: 'category', size: 20),
                text: 'Categorías',
              ),
              if (_showPhotoTab())
                const Tab(
                  icon: AppSvgIcon(assetName: 'camera', size: 20),
                  text: 'Foto',
                ),
            ],
          ),
        ),
        body: SafeArea(
          child: ResponsiveContainer(
            padding: EdgeInsets.all(tokens.spaceLg),
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildSearchTab(theme, colorScheme, tokens),
                _buildCategoriesTab(theme, colorScheme, tokens),
                if (_showPhotoTab()) _buildPhotoTab(theme, colorScheme, tokens),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSearchTab(
    ThemeData theme,
    ColorScheme colorScheme,
    AppDesignTokens tokens,
  ) {
    final query = _searchController.text.trim();
    final closest = query.isNotEmpty
        ? IngredientCatalog.instance.getClosestMatch(query)
        : null;

    final searchField = TextFormField(
      controller: _searchController,
      focusNode: _searchFocusNode,
      autofocus: true,
      textInputAction: TextInputAction.done,
      onEditingComplete: () {},
      onFieldSubmitted: (_) => _submitTextSearch(),
      decoration: InputDecoration(
        labelText: 'Nombre del ingrediente',
        hintText: 'Ej. Pechuga de pollo, Tomate, Frijol',
        prefixIcon: Padding(
          padding: const EdgeInsets.all(12),
          child: AppSvgIcon(
            assetName: 'search',
            size: 18,
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        suffixIcon: _searchController.text.isNotEmpty
            ? IconButton(
                tooltip: 'Limpiar búsqueda',
                icon: AppSvgIcon(
                  assetName: 'close',
                  size: 18,
                  color: colorScheme.onSurfaceVariant,
                ),
                onPressed: () {
                  _searchController.clear();
                },
              )
            : null,
      ),
    );

    final saveButton = FilledButton.icon(
      onPressed: _isSaving ? null : _submitTextSearch,
      icon: _isSaving
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : AppSvgIcon(
              assetName: 'check',
              size: 18,
              color: colorScheme.onPrimary,
            ),
      label: const Text('Guardar'),
    );

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final textScale = MediaQuery.textScalerOf(context).scale(1.0);
                  final stackVertically =
                      constraints.maxWidth < 340 || textScale > 1.4;
                  if (stackVertically) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        searchField,
                        SizedBox(height: tokens.spaceSm),
                        saveButton,
                      ],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: searchField),
                      SizedBox(width: tokens.spaceSm),
                      saveButton,
                    ],
                  );
                },
              ),
              AnimatedSwitcher(
                duration: AppMotion.duration(context, AppMotion.fast),
                child: _showEnterTip
                    ? Padding(
                        key: const ValueKey('enter_tip_banner'),
                        padding: EdgeInsets.only(top: tokens.spaceMd),
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: tokens.spaceMd,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: colorScheme.primary.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Row(
                            children: [
                              AppSvgIcon(
                                assetName: 'info',
                                size: 20,
                                color: colorScheme.onPrimaryContainer,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Consejo: Al presionar Enter se agregará automáticamente el primer ingrediente de la lista.',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: colorScheme.onPrimaryContainer,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              IconButton(
                                icon: AppSvgIcon(
                                  assetName: 'close',
                                  size: 18,
                                  color: colorScheme.onPrimaryContainer,
                                ),
                                tooltip: 'Cerrar consejo',
                                onPressed: () {
                                  setState(() {
                                    _showEnterTip = false;
                                  });
                                },
                              ),
                            ],
                          ),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
              SizedBox(height: tokens.spaceLg),
              if (query.isNotEmpty && _suggestions.isNotEmpty)
                Padding(
                  padding: EdgeInsets.symmetric(vertical: tokens.spaceSm),
                  child: Semantics(
                    header: true,
                    child: Text(
                      'Sugerencias:',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (query.isNotEmpty) ...[
          if (_suggestions.isNotEmpty)
            SliverList.separated(
              itemCount: _suggestions.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final suggestion = _suggestions[index];
                return ListTile(
                  minTileHeight: 48,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: tokens.spaceSm,
                    vertical: tokens.spaceXs,
                  ),
                  title: Text(
                    suggestion,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  trailing: AppSvgIcon(
                    assetName: 'plus',
                    size: 20,
                    color: colorScheme.primary,
                  ),
                  onTap: () => _selectAndAddIngredient(suggestion),
                );
              },
            )
          else
            SliverToBoxAdapter(
              child: Card(
                color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                child: Padding(
                  padding: EdgeInsets.all(tokens.spaceLg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Sin sugerencias exactas',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: tokens.spaceXs),
                      Text(
                        'Al presionar "Guardar", se aplicará la coincidencia más cercana: "${closest ?? query}".',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ] else
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(vertical: tokens.spaceSm),
                  child: Semantics(
                    header: true,
                    child: Text(
                      'Ingredientes sugeridos para agregar rápido:',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                Wrap(
                  spacing: tokens.spaceSm,
                  runSpacing: tokens.spaceSm,
                  children: [
                    'Tomate',
                    'Cebolla blanca',
                    'Pechuga de pollo',
                    'Frijoles negros',
                    'Arroz blanco',
                    'Huevos',
                    'Limón',
                    'Aguacate',
                    'Ajo',
                    'Papas',
                  ].map((name) {
                    return ActionChip(
                      label: Text(name),
                      avatar: AppSvgIcon(
                        assetName: 'plus',
                        size: 14,
                        color: colorScheme.primary,
                      ),
                      onPressed: () => _selectAndAddIngredient(name),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildCategoriesTab(
    ThemeData theme,
    ColorScheme colorScheme,
    AppDesignTokens tokens,
  ) {
    final currentList = _categoryStack.isEmpty
        ? IngredientCatalog.instance.categories
        : _categoryStack.last.children;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_categoryStack.isNotEmpty) ...[
          Padding(
            padding: EdgeInsets.only(bottom: tokens.spaceMd),
            child: Row(
              children: [
                IconButton.filledTonal(
                  tooltip: 'Volver al nivel anterior',
                  icon: AppSvgIcon(
                    assetName: 'arrow_back',
                    size: 20,
                    color: colorScheme.onSecondaryContainer,
                  ),
                  onPressed: () {
                    setState(() {
                      _categoryStack.removeLast();
                    });
                  },
                ),
                SizedBox(width: tokens.spaceSm),
                Expanded(
                  child: Text(
                    _categoryStack.map((n) => n.name).join(' > '),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.primary,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ] else ...[
          Padding(
            padding: EdgeInsets.only(bottom: tokens.spaceMd),
            child: Semantics(
              header: true,
              child: Text(
                'Selecciona una categoría de alimentos:',
                style: theme.textTheme.titleSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
        Expanded(
          child: AnimatedSwitcher(
            duration: AppMotion.duration(context, AppMotion.fast),
            child: ListView.separated(
              key: ValueKey('cat_depth_${_categoryStack.length}_${_categoryStack.isEmpty ? 'root' : _categoryStack.last.name}'),
              itemCount: currentList.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final node = currentList[index];
                if (node.isLeaf) {
                  return ListTile(
                    minTileHeight: 48,
                    title: Text(
                      node.name,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    trailing: AppSvgIcon(
                      assetName: 'plus',
                      size: 20,
                      color: colorScheme.primary,
                    ),
                    onTap: () => _selectAndAddIngredient(node.name),
                  );
                } else {
                  return ListTile(
                    minTileHeight: 48,
                    title: Text(
                      node.name,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    trailing: AppSvgIcon(
                      assetName: 'chevron_right',
                      size: 20,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    onTap: () {
                      setState(() {
                        _categoryStack.add(node);
                      });
                    },
                  );
                }
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPhotoTab(
    ThemeData theme,
    ColorScheme colorScheme,
    AppDesignTokens tokens,
  ) {
    final fridgeCard = Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(tokens.radiusLg),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: EdgeInsets.all(tokens.spaceMd),
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(tokens.radiusMd),
                  ),
                  child: AppSvgIcon(
                    assetName: 'fridge',
                    color: colorScheme.onPrimaryContainer,
                    size: 28,
                  ),
                ),
                SizedBox(width: tokens.spaceLg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Escanear refrigerador',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: tokens.spaceXs),
                      Text(
                        'Detecta automáticamente los alimentos y productos en tu refrigerador o despensa a partir de una foto.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: tokens.spaceLg),
            FilledButton.icon(
              onPressed: () {
                FridgeScannerScreen.navigate(
                  context,
                  storageService: _storageService,
                  visionService: widget.visionService,
                );
              },
              icon: AppSvgIcon(
                assetName: 'fridge',
                size: 18,
                color: colorScheme.onPrimary,
              ),
              label: const Text('Escanear refrigerador'),
            ),
          ],
        ),
      ),
    );

    final receiptCard = Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(tokens.radiusLg),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: EdgeInsets.all(tokens.spaceMd),
                  decoration: BoxDecoration(
                    color: colorScheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(tokens.radiusMd),
                  ),
                  child: AppSvgIcon(
                    assetName: 'receipt',
                    color: colorScheme.onSecondaryContainer,
                    size: 28,
                  ),
                ),
                SizedBox(width: tokens.spaceLg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Escanear recibo',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: tokens.spaceXs),
                      Text(
                        'Extrae alimentos comprados y montos en Quetzales desde una fotografía de tu ticket o factura de supermercado.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: tokens.spaceLg),
            FilledButton.icon(
              onPressed: () {
                ReceiptScannerScreen.navigate(
                  context,
                  storageService: _storageService,
                  parserService: widget.parserService,
                );
              },
              icon: AppSvgIcon(
                assetName: 'receipt',
                size: 18,
                color: colorScheme.onPrimary,
              ),
              label: const Text('Escanear recibo'),
            ),
          ],
        ),
      ),
    );

    final settings = SettingsController.instance;
    final cards = <Widget>[
      if (settings.enableFridgeScanner) fridgeCard,
      if (settings.enableReceiptScanner) receiptCard,
    ];

    return SingleChildScrollView(
      child: AdaptiveCardGrid(
        itemCount: cards.length,
        spacing: tokens.spaceLg,
        itemBuilder: (_, index) => cards[index],
      ),
    );
  }
}
