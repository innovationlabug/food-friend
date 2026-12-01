import 'package:flutter/material.dart';
import '../../../core/responsive/responsive_layout.dart';
import '../../../core/settings/settings_controller.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../core/widgets/adaptive_app_scaffold.dart';
import '../../../core/widgets/app_navigation_drawer.dart';
import '../../../core/widgets/app_svg_icon.dart';

/// Application customization screen accessible from the hamburger menu.
/// Allows switching experience modes (`Simple`, `Completa`, `Personalizada`),
/// toggling individual optional features by category, and configuring core
/// ingredient/appearance preferences.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    this.initialSection = SettingsSection.home,
    this.controller,
  });

  /// Determines which settings section should be prioritized at the top.
  final SettingsSection initialSection;

  /// Optional controller override for testing.
  final SettingsController? controller;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final SettingsController _controller;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? SettingsController.instance;
    _controller.load();
  }

  Future<void> _handleResetTooltips() async {
    await _controller.resetTooltips();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        const SnackBar(
          content: Text('Consejos restablecidos. Se mostrarán nuevamente.'),
          duration: Duration(seconds: 2),
        ),
      );
  }

  Future<void> _handleResetStartingPath() async {
    await _controller.resetStartingPathHighlight();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            'Guía de inicio restablecida. Se mostrará al volver a Inicio.',
          ),
          duration: Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return AdaptiveAppScaffold(
      isSettingsScreen: true,
      settingsSection: widget.initialSection,
      appBar: AppBar(
        leadingWidth: appBarLeadingWidth(context),
        leading: const AppBarLeading(),
        title: const Text('Configuración'),
      ),
      body: SafeArea(
        child: ResponsiveContainer(
          padding: EdgeInsets.all(tokens.spaceLg),
          child: ListenableBuilder(
            listenable: Listenable.merge([_controller, ThemeController.instance]),
            builder: (context, _) {
              final orderedSections =
                  widget.initialSection == SettingsSection.ingredients
                      ? [
                          _buildIngredientsSection(context),
                          SizedBox(height: tokens.spaceLg + 4),
                          _buildExperienceAndFeaturesSection(context),
                        ]
                      : [
                          _buildExperienceAndFeaturesSection(context),
                          SizedBox(height: tokens.spaceLg + 4),
                          _buildIngredientsSection(context),
                        ];

              return SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ...orderedSections,
                    SizedBox(height: tokens.spaceLg + 4),
                    _buildAppearanceSection(context),
                    SizedBox(height: tokens.spaceLg),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(
    BuildContext context, {
    required String iconName,
    required String title,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final tokens = context.tokens;

    return Semantics(
      header: true,
      child: Padding(
        padding: EdgeInsets.only(left: tokens.spaceXs, bottom: tokens.spaceSm),
        child: Row(
          children: [
            AppSvgIcon(
              assetName: iconName,
              size: 18,
              color: colorScheme.primary,
            ),
            SizedBox(width: tokens.spaceSm),
            Expanded(
              child: Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExperienceAndFeaturesSection(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final tokens = context.tokens;
    final activeMode = _controller.experienceMode;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSectionHeader(
          context,
          iconName: 'settings',
          title: 'Modo y funciones',
        ),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: EdgeInsets.all(tokens.spaceLg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Modo de uso',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: tokens.spaceXs),
                Text(
                  activeMode.description,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                SizedBox(height: tokens.spaceMd),
                SegmentedButton<ExperienceMode>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment<ExperienceMode>(
                      value: ExperienceMode.simple,
                      label: Text('Simple'),
                    ),
                    ButtonSegment<ExperienceMode>(
                      value: ExperienceMode.full,
                      label: Text('Completa'),
                    ),
                    ButtonSegment<ExperienceMode>(
                      value: ExperienceMode.custom,
                      label: Text('Personalizada'),
                    ),
                  ],
                  selected: {activeMode},
                  onSelectionChanged: (selected) {
                    if (selected.isNotEmpty) {
                      _controller.applyExperienceMode(selected.first);
                    }
                  },
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: tokens.spaceMd),
        _buildStartingPathCard(context),
        SizedBox(height: tokens.spaceMd),
        AdaptiveCardGrid(
          itemCount: FeatureCategory.values.length,
          twoColumnMinWidth: 820,
          equalizeRowHeight: false,
          spacing: tokens.spaceMd,
          itemBuilder: (context, index) => _buildFeatureCategoryCard(
            context,
            FeatureCategory.values[index],
          ),
        ),
      ],
    );
  }

  Widget _buildStartingPathCard(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final tokens = context.tokens;
    final stage = _controller.startingPathStage;
    final isActive = stage != StartingPathStage.completed;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: EdgeInsets.all(tokens.spaceLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: AppSvgIcon(
                    assetName: 'sparkles',
                    size: 20,
                    color: colorScheme.primary,
                  ),
                ),
                SizedBox(width: tokens.spaceLg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Guía de inicio',
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isActive
                            ? 'La guía está activa en Inicio (paso ${stage == StartingPathStage.addIngredients ? '1' : '2'} de 2).'
                            : 'Vuelve a resaltar los pasos iniciales: primero agregar ingredientes y luego elegir qué cocinar.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: tokens.spaceMd),
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton.icon(
                key: const ValueKey('reset_starting_path_button'),
                onPressed: _handleResetStartingPath,
                icon: AppSvgIcon(
                  assetName: 'refresh',
                  size: 18,
                  color: colorScheme.primary,
                ),
                label: const Text('Restablecer guía de inicio'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureCategoryCard(
    BuildContext context,
    FeatureCategory category,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final tokens = context.tokens;
    final features = category.features;
    final hasMasterSwitch = features.length > 1;
    final enabledCount =
        features.where((f) => _controller.isFeatureEnabled(f)).length;
    final allEnabled = _controller.isCategoryEnabled(category);

    final leadingBadge = AnimatedContainer(
      duration: AppMotion.duration(context, AppMotion.fast),
      padding: EdgeInsets.all(tokens.spaceSm),
      decoration: BoxDecoration(
        color: allEnabled
            ? colorScheme.primaryContainer
            : colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(10),
      ),
      child: AppSvgIcon(
        assetName: category.iconName,
        size: 18,
        color: allEnabled
            ? colorScheme.onPrimaryContainer
            : colorScheme.onSurfaceVariant,
      ),
    );

    final titleText = Text(
      category.label,
      style: theme.textTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.bold,
      ),
    );

    final subtitleText = Text(
      hasMasterSwitch
          ? 'Activa o desactiva todas ($enabledCount/${features.length} activas)'
          : category.description,
      style: theme.textTheme.bodySmall?.copyWith(
        color: colorScheme.onSurfaceVariant,
      ),
    );

    final childrenColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (int i = 0; i < features.length; i++) ...[
          if (i > 0) const Divider(height: 1, indent: 12, endIndent: 16),
          _buildFeatureSwitchTile(
            context,
            features[i],
            indented: hasMasterSwitch,
          ),
        ],
      ],
    );

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(tokens.radiusLg),
        side: BorderSide(color: tokens.subtleCardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          hasMasterSwitch
              ? SwitchListTile(
                  key: ValueKey('category_switch_${category.name}'),
                  tileColor:
                      colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
                  contentPadding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                  secondary: leadingBadge,
                  title: titleText,
                  subtitle: subtitleText,
                  value: allEnabled,
                  onChanged: (value) {
                    _controller.setCategoryEnabled(category, value);
                  },
                )
              : ListTile(
                  tileColor:
                      colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
                  contentPadding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                  leading: leadingBadge,
                  title: titleText,
                  subtitle: subtitleText,
                ),
          const Divider(height: 1),
          if (hasMasterSwitch)
            Padding(
              padding: const EdgeInsets.only(left: 24),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(
                    left: BorderSide(
                      color: colorScheme.outlineVariant,
                      width: 2,
                    ),
                  ),
                ),
                child: childrenColumn,
              ),
            )
          else
            childrenColumn,
        ],
      ),
    );
  }

  Widget _buildFeatureSwitchTile(
    BuildContext context,
    OptionalFeature feature, {
    bool indented = false,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final enabled = _controller.isFeatureEnabled(feature);

    return SwitchListTile(
      contentPadding: EdgeInsets.fromLTRB(indented ? 12 : 16, 2, 16, 2),
      secondary: AppSvgIcon(
        assetName: feature.iconName,
        size: 20,
        color: enabled ? colorScheme.primary : colorScheme.onSurfaceVariant,
      ),
      title: Text(feature.title),
      subtitle: Text(feature.description),
      value: enabled,
      onChanged: (value) {
        _controller.setFeatureEnabled(feature, value);
      },
    );
  }

  Widget _buildIngredientsSection(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final tokens = context.tokens;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSectionHeader(
          context,
          iconName: 'restaurant',
          title: 'Lista y registro de ingredientes',
        ),
        Card(
          margin: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SwitchListTile(
                secondary: AppSvgIcon(
                  assetName: 'arrow_back',
                  size: 20,
                  color: colorScheme.primary,
                ),
                title: const Text('Volver automáticamente a la lista'),
                subtitle: const Text(
                  'Regresa a la lista de ingredientes después de agregar un solo ingrediente.',
                ),
                value: _controller.autoReturnAfterAddingIngredient,
                onChanged: (value) {
                  _controller.setAutoReturnAfterAddingIngredient(value);
                },
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              Padding(
                padding: EdgeInsets.all(tokens.spaceLg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: AppSvgIcon(
                            assetName: 'info',
                            size: 20,
                            color: colorScheme.primary,
                          ),
                        ),
                        SizedBox(width: tokens.spaceLg),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Consejos de ayuda',
                                style: theme.textTheme.bodyLarge,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Vuelve a mostrar consejos cerrados anteriormente, como el aviso de presionar Enter para agregar un ingrediente.',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: tokens.spaceMd),
                    Align(
                      alignment: Alignment.centerRight,
                      child: OutlinedButton.icon(
                        onPressed: _handleResetTooltips,
                        icon: AppSvgIcon(
                          assetName: 'refresh',
                          size: 18,
                          color: colorScheme.primary,
                        ),
                        label: const Text('Restablecer consejos'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAppearanceSection(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final tokens = context.tokens;
    final currentMode = ThemeController.instance.themeMode;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSectionHeader(
          context,
          iconName: ThemeController.instance.isDarkMode ? 'moon' : 'sun',
          title: 'Apariencia',
        ),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: EdgeInsets.all(tokens.spaceLg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Tema de la aplicación',
                  style: theme.textTheme.bodyLarge,
                ),
                SizedBox(height: tokens.spaceXs),
                Text(
                  'Elige entre tema claro u oscuro.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                SizedBox(height: tokens.spaceMd),
                SegmentedButton<ThemeMode>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment<ThemeMode>(
                      value: ThemeMode.light,
                      icon: AppSvgIcon(assetName: 'sun', size: 16),
                      label: Text('Claro'),
                    ),
                    ButtonSegment<ThemeMode>(
                      value: ThemeMode.dark,
                      icon: AppSvgIcon(assetName: 'moon', size: 16),
                      label: Text('Oscuro'),
                    ),
                  ],
                  selected: {currentMode},
                  onSelectionChanged: (selected) {
                    if (selected.isNotEmpty) {
                      ThemeController.instance.setThemeMode(selected.first);
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
