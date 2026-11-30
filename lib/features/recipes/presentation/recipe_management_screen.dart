import 'package:flutter/material.dart';
import '../../../core/responsive/responsive_layout.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/string_normalizer.dart';
import '../../../core/widgets/adaptive_app_scaffold.dart';
import '../../../core/widgets/app_navigation_drawer.dart';
import '../../../core/widgets/app_svg_icon.dart';
import '../data/recipe_history_service.dart';
import '../domain/recipe.dart';
import '../domain/recipe_history_record.dart';
import '../domain/recipe_preference.dart';
import 'recipe_detail_screen.dart';
import 'widgets/recipe_preference_style.dart';

/// Screen allowing users to view, manage, and filter all recipes,
/// review cooking history frequency, and modify preference marks (including unhiding 'Nunca' recipes).
class RecipeManagementScreen extends StatefulWidget {
  const RecipeManagementScreen({
    super.key,
    this.historyService,
  });

  final RecipeHistoryService? historyService;

  @override
  State<RecipeManagementScreen> createState() => _RecipeManagementScreenState();
}

enum _CookedFilter {
  todas,
  cocinadas,
  noCocinadas;

  String get label {
    switch (this) {
      case _CookedFilter.todas:
        return 'Todas';
      case _CookedFilter.cocinadas:
        return 'Cocinadas';
      case _CookedFilter.noCocinadas:
        return 'No cocinadas';
    }
  }
}

class _RecipeManagementScreenState extends State<RecipeManagementScreen> {
  late final RecipeHistoryService _historyService;
  bool _isLoading = true;
  List<Recipe> _allRecipes = [];
  Map<String, RecipeHistoryRecord> _history = {};
  _CookedFilter _activeCookedFilter = _CookedFilter.todas;
  RecipePreference? _activePreferenceFilter;
  String? _selectedCategory;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  static const List<({RecipePreference pref, String label})> _preferenceFilterOptions = [
    (pref: RecipePreference.favorite, label: 'Favoritas'),
    (pref: RecipePreference.liked, label: 'Me gustó'),
    (pref: RecipePreference.disliked, label: 'No me gustó'),
    (pref: RecipePreference.never, label: 'Ocultas'),
    (pref: RecipePreference.none, label: 'Sin marcar'),
  ];

  static const List<String> _baseMealCategories = [
    'Desayuno',
    'Almuerzo',
    'Cena',
    'Sopas y Caldos',
    'Ensaladas',
  ];

  List<String> get _availableCategories {
    final list = <String>[..._baseMealCategories];
    for (final recipe in _allRecipes) {
      final cat = recipe.category?.trim();
      if (cat != null && cat.isNotEmpty) {
        final norm = cat[0].toUpperCase() + cat.substring(1);
        if (!list.any((existing) => existing.toLowerCase() == norm.toLowerCase())) {
          list.add(norm);
        }
      }
    }
    return list;
  }

  bool _matchesCategory(Recipe recipe, String? category) {
    if (category == null) return true;
    final rCat = recipe.category?.trim().toLowerCase();
    if (rCat == null) return false;
    final fCat = category.trim().toLowerCase();
    return rCat == fCat || rCat.contains(fCat) || fCat.contains(rCat);
  }

  bool _matchesCookedFilter(Recipe recipe, _CookedFilter filter) {
    final record = _history[recipe.id] ?? RecipeHistoryRecord(recipeId: recipe.id);
    switch (filter) {
      case _CookedFilter.todas:
        return true;
      case _CookedFilter.cocinadas:
        return record.timesCooked > 0;
      case _CookedFilter.noCocinadas:
        return record.timesCooked == 0;
    }
  }

  bool _matchesPreferenceFilter(Recipe recipe, RecipePreference? pref) {
    if (pref == null) return true;
    final record = _history[recipe.id] ?? RecipeHistoryRecord(recipeId: recipe.id);
    return record.preference == pref;
  }

  bool _matchesSearch(Recipe recipe) {
    if (_searchQuery.isEmpty) return true;
    final normalizedTitle = StringNormalizer.normalize(recipe.title);
    if (normalizedTitle.contains(_searchQuery)) return true;
    final cat = recipe.category;
    if (cat != null && StringNormalizer.normalize(cat).contains(_searchQuery)) {
      return true;
    }
    return false;
  }

  @override
  void initState() {
    super.initState();
    _historyService = widget.historyService ?? RecipeHistoryService();
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
    });

    final recipes = await _historyService.getAllKnownRecipes();
    final history = await _historyService.getHistory();

    if (!mounted) return;
    setState(() {
      _allRecipes = recipes;
      _history = history;
      _isLoading = false;
    });
  }

  List<Recipe> get _filteredRecipes {
    return _allRecipes
        .where(
          (recipe) =>
              _matchesSearch(recipe) &&
              _matchesCookedFilter(recipe, _activeCookedFilter) &&
              _matchesPreferenceFilter(recipe, _activePreferenceFilter) &&
              _matchesCategory(recipe, _selectedCategory),
        )
        .toList();
  }

  int _countForCookedFilter(_CookedFilter filter) {
    if (filter == _CookedFilter.todas) {
      return _allRecipes.where(_matchesSearch).length;
    }
    return _allRecipes
        .where(
          (recipe) =>
              _matchesSearch(recipe) &&
              _matchesCookedFilter(recipe, filter) &&
              _matchesPreferenceFilter(recipe, _activePreferenceFilter) &&
              _matchesCategory(recipe, _selectedCategory),
        )
        .length;
  }

  int _countForPreferenceFilter(RecipePreference pref) {
    return _allRecipes
        .where(
          (recipe) =>
              _matchesSearch(recipe) &&
              _matchesCookedFilter(recipe, _activeCookedFilter) &&
              _matchesPreferenceFilter(recipe, pref) &&
              _matchesCategory(recipe, _selectedCategory),
        )
        .length;
  }

  int _countForCategory(String category) {
    return _allRecipes
        .where(
          (recipe) =>
              _matchesSearch(recipe) &&
              _matchesCookedFilter(recipe, _activeCookedFilter) &&
              _matchesPreferenceFilter(recipe, _activePreferenceFilter) &&
              _matchesCategory(recipe, category),
        )
        .length;
  }

  Future<void> _updatePreference(Recipe recipe, RecipePreference target) async {
    final currentPref = _history[recipe.id]?.preference ?? RecipePreference.none;
    final newPref = currentPref == target ? RecipePreference.none : target;

    final updatedRecord = await _historyService.setPreference(
      recipe.id,
      newPref,
      recipe: recipe,
    );

    if (!mounted) return;
    setState(() {
      _history[recipe.id] = updatedRecord;
    });

    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();

    String message;
    if (currentPref == RecipePreference.never && newPref != RecipePreference.never) {
      message = 'Receta restablecida para sugerencias';
    } else if (newPref == RecipePreference.none) {
      message = 'Preferencia eliminada';
    } else if (newPref == RecipePreference.never) {
      message = 'Receta oculta de sugerencias';
    } else {
      message = 'Marcada como ${newPref.label}';
    }

    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return AdaptiveAppScaffold(
      currentDestination: AppDestination.recipeManagement,
      showBottomNavigation: false,
      appBar: AppBar(
        leadingWidth: appBarLeadingWidth(context),
        leading: const AppBarLeading(),
        title: const Text(
          'Gestión de Recetas',
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: SafeArea(
        child: ResponsiveContainer(
          padding: EdgeInsets.symmetric(
            horizontal: tokens.spaceLg,
            vertical: tokens.spaceMd,
          ),
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildHeader(context),
                          SizedBox(height: tokens.spaceXs),
                          _buildSearchField(context),
                          SizedBox(height: tokens.spaceSm),
                          _buildCookedFilterRow(context),
                          SizedBox(height: tokens.spaceXs),
                          _buildPreferenceFilterRow(context),
                          SizedBox(height: tokens.spaceXs),
                          _buildCategoryFilterRow(context),
                          SizedBox(height: tokens.spaceSm),
                        ],
                      ),
                    ),
                    ..._buildRecipeSlivers(context),
                    SliverToBoxAdapter(child: SizedBox(height: tokens.spaceLg)),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildSearchField(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return TextField(
      controller: _searchController,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'Buscar receta por nombre o categoría...',
        isDense: true,
        contentPadding: EdgeInsets.symmetric(
          horizontal: tokens.spaceMd,
          vertical: 12,
        ),
        prefixIcon: Padding(
          padding: const EdgeInsets.all(10),
          child: AppSvgIcon(
            assetName: 'search',
            size: 18,
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        suffixIcon: _searchQuery.isNotEmpty
            ? IconButton(
                tooltip: 'Limpiar búsqueda',
                icon: AppSvgIcon(
                  assetName: 'close',
                  size: 18,
                  color: colorScheme.onSurfaceVariant,
                ),
                onPressed: () {
                  _searchController.clear();
                  setState(() {
                    _searchQuery = '';
                  });
                },
              )
            : null,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(tokens.radiusMd),
        ),
      ),
      onChanged: (value) {
        setState(() {
          _searchQuery = StringNormalizer.normalize(value);
        });
      },
    );
  }

  Widget _buildHeader(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Row(
      children: [
        Flexible(
          child: Semantics(
            header: true,
            child: Text(
              'Administra tu recetario',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        const SizedBox(width: 4),
        Semantics(
          button: true,
          label: 'Información sobre gestión de recetas',
          child: Focus(
            child: Tooltip(
              message:
                  'Aquí puedes ver todas las recetas, consultar cuántas veces las has cocinado y marcarlas fácilmente como Favorita, Me gustó, No me gustó u ocultarlas.',
              triggerMode: TooltipTriggerMode.tap,
              preferBelow: true,
              margin: const EdgeInsets.symmetric(horizontal: 20),
              child: SizedBox(
                width: 48,
                height: 48,
                child: Center(
                  child: AppSvgIcon(
                    assetName: 'info',
                    size: 20,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStyledFilterChip(
    BuildContext context, {
    required String label,
    required bool isSelected,
    required VoidCallback onSelected,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: FilterChip(
        selected: isSelected,
        showCheckmark: false,
        materialTapTargetSize: MaterialTapTargetSize.padded,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        labelPadding: const EdgeInsets.symmetric(horizontal: 4),
        label: Text(label),
        labelStyle: theme.textTheme.labelMedium?.copyWith(
          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
          color: isSelected
              ? colorScheme.onPrimaryContainer
              : colorScheme.onSurface,
        ),
        selectedColor: colorScheme.primaryContainer,
        backgroundColor: colorScheme.surface,
        side: BorderSide(
          color: isSelected ? colorScheme.primary : colorScheme.outlineVariant,
        ),
        onSelected: (_) => onSelected(),
      ),
    );
  }

  Widget _buildCookedFilterRow(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _CookedFilter.values.map((filter) {
          final isSelected = filter == _CookedFilter.todas
              ? (_activeCookedFilter == _CookedFilter.todas &&
                  _activePreferenceFilter == null &&
                  _selectedCategory == null)
              : _activeCookedFilter == filter;
          final count = _countForCookedFilter(filter);

          return _buildStyledFilterChip(
            context,
            label: '${filter.label} ($count)',
            isSelected: isSelected,
            onSelected: () {
              setState(() {
                if (filter == _CookedFilter.todas) {
                  _activeCookedFilter = _CookedFilter.todas;
                  _activePreferenceFilter = null;
                  _selectedCategory = null;
                } else {
                  _activeCookedFilter =
                      _activeCookedFilter == filter ? _CookedFilter.todas : filter;
                }
              });
            },
          );
        }).toList(),
      ),
    );
  }

  Widget _buildPreferenceFilterRow(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _preferenceFilterOptions.map((option) {
          final isSelected = _activePreferenceFilter == option.pref;
          final count = _countForPreferenceFilter(option.pref);

          return _buildStyledFilterChip(
            context,
            label: '${option.label} ($count)',
            isSelected: isSelected,
            onSelected: () {
              setState(() {
                _activePreferenceFilter =
                    _activePreferenceFilter == option.pref ? null : option.pref;
              });
            },
          );
        }).toList(),
      ),
    );
  }

  Widget _buildCategoryFilterRow(BuildContext context) {
    final categories = _availableCategories;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: categories.map((cat) {
          final isSelected = _selectedCategory == cat;
          final count = _countForCategory(cat);

          return _buildStyledFilterChip(
            context,
            label: '$cat ($count)',
            isSelected: isSelected,
            onSelected: () {
              setState(() {
                _selectedCategory = _selectedCategory == cat ? null : cat;
              });
            },
          );
        }).toList(),
      ),
    );
  }

  String _emptyMessageForActiveFilters() {
    switch (_activePreferenceFilter) {
      case RecipePreference.favorite:
        return 'Aún no has marcado ninguna receta como Favorita.';
      case RecipePreference.liked:
        return 'Aún no has marcado ninguna receta con Me gustó.';
      case RecipePreference.disliked:
        return 'No tienes recetas marcadas con No me gustó.';
      case RecipePreference.never:
        return 'No tienes recetas ocultas.';
      case RecipePreference.none:
        return 'No hay recetas sin preferencia marcada en esta vista.';
      case null:
        switch (_activeCookedFilter) {
          case _CookedFilter.todas:
            return 'No se encontraron recetas en el catálogo.';
          case _CookedFilter.cocinadas:
            return 'Aún no has registrado ninguna receta cocinada.';
          case _CookedFilter.noCocinadas:
            return 'Todas las recetas del catálogo ya han sido cocinadas.';
        }
    }
  }

  List<Widget> _buildRecipeSlivers(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final tokens = context.tokens;
    final recipes = _filteredRecipes;

    if (recipes.isEmpty) {
      if (_selectedCategory != null) {
        return [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Padding(
                padding: EdgeInsets.all(tokens.spaceXl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppSvgIcon(
                      assetName: 'restaurant',
                      size: 40,
                      color: colorScheme.outline,
                    ),
                    SizedBox(height: tokens.spaceMd),
                    Text(
                      'No se encontraron recetas de tipo "$_selectedCategory" en esta vista.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    SizedBox(height: tokens.spaceLg),
                    OutlinedButton.icon(
                      onPressed: () {
                        setState(() {
                          _selectedCategory = null;
                        });
                      },
                      icon: AppSvgIcon(
                        assetName: 'close',
                        size: 16,
                        color: colorScheme.primary,
                      ),
                      label: const Text('Mostrar todas las categorías'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ];
      }

      if (_searchQuery.isNotEmpty) {
        return [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Padding(
                padding: EdgeInsets.all(tokens.spaceXl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppSvgIcon(
                      assetName: 'search',
                      size: 40,
                      color: colorScheme.outline,
                    ),
                    SizedBox(height: tokens.spaceMd),
                    Text(
                      'No se encontraron recetas que coincidan con "${_searchController.text.trim()}".',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    SizedBox(height: tokens.spaceLg),
                    OutlinedButton.icon(
                      onPressed: () {
                        _searchController.clear();
                        setState(() {
                          _searchQuery = '';
                        });
                      },
                      icon: AppSvgIcon(
                        assetName: 'close',
                        size: 16,
                        color: colorScheme.primary,
                      ),
                      label: const Text('Limpiar búsqueda'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ];
      }

      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: Padding(
              padding: EdgeInsets.all(tokens.spaceXl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppSvgIcon(
                    assetName: 'restaurant',
                    size: 40,
                    color: colorScheme.outline,
                  ),
                  SizedBox(height: tokens.spaceMd),
                  Text(
                    _emptyMessageForActiveFilters(),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ];
    }

    return [
      SliverAdaptiveCardGrid(
        itemCount: recipes.length,
        twoColumnMinWidth: 840,
        spacing: tokens.spaceMd,
        itemBuilder: (context, index) {
          final recipe = recipes[index];
          final record =
              _history[recipe.id] ?? RecipeHistoryRecord(recipeId: recipe.id);
          return _buildRecipeCard(context, recipe, record);
        },
      ),
    ];
  }

  Widget _buildRecipeCard(
    BuildContext context,
    Recipe recipe,
    RecipeHistoryRecord record,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final tokens = context.tokens;

    final cookedText = record.timesCooked == 0
        ? 'Sin cocinar aún'
        : (record.timesCooked == 1
            ? 'Cocinada 1 vez'
            : 'Cocinada ${record.timesCooked} veces');

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(tokens.radiusMd),
        side: BorderSide(color: tokens.subtleCardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          InkWell(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => RecipeDetailScreen(
                    recipe: recipe,
                    historyService: _historyService,
                  ),
                ),
              ).then((_) => _loadData());
            },
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                tokens.spaceLg,
                tokens.spaceLg,
                tokens.spaceLg,
                tokens.spaceSm,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          recipe.title,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (recipe.category != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            recipe.category!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  SizedBox(width: tokens.spaceSm),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: record.timesCooked > 0
                          ? colorScheme.primaryContainer.withValues(alpha: 0.6)
                          : colorScheme.surfaceContainerHighest
                              .withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(tokens.radiusSm),
                    ),
                    child: Text(
                      cookedText,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: record.timesCooked > 0
                            ? colorScheme.onPrimaryContainer
                            : colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              tokens.spaceLg,
              0,
              tokens.spaceLg,
              tokens.spaceSm,
            ),
            child: Wrap(
              spacing: 4,
              runSpacing: 0,
              children: [
                for (final pref in [
                  RecipePreference.favorite,
                  RecipePreference.liked,
                  RecipePreference.disliked,
                  RecipePreference.never,
                ])
                  _buildSmallPreferenceChip(
                    context,
                    recipe: recipe,
                    preference: pref,
                    iconName: RecipePreferenceStyle.iconFor(pref),
                    label: RecipePreferenceStyle.labelFor(
                      pref,
                      isSelected: record.preference == pref,
                    ),
                    isSelected: record.preference == pref,
                    activeColor: RecipePreferenceStyle.colorFor(context, pref),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSmallPreferenceChip(
    BuildContext context, {
    required Recipe recipe,
    required RecipePreference preference,
    required String iconName,
    required String label,
    required bool isSelected,
    required Color activeColor,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final tokens = context.tokens;

    return Semantics(
      button: true,
      toggled: isSelected,
      label: '$label para ${recipe.title}',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(tokens.radiusSm),
        onTap: () => _updatePreference(recipe, preference),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          child: Center(
            widthFactor: 1.0,
            child: AnimatedContainer(
              duration: AppMotion.duration(context, AppMotion.fast),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected
                    ? activeColor.withValues(alpha: 0.14)
                    : colorScheme.surfaceContainerHighest
                        .withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: isSelected
                      ? activeColor
                      : colorScheme.outlineVariant.withValues(alpha: 0.5),
                  width: isSelected ? 1.5 : 1.0,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppSvgIcon(
                    assetName: iconName,
                    size: 14,
                    color: isSelected
                        ? activeColor
                        : colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    label,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight:
                          isSelected ? FontWeight.bold : FontWeight.w500,
                      color: isSelected
                          ? activeColor
                          : colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
