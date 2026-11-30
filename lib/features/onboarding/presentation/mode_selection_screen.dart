import 'package:flutter/material.dart';
import '../../../core/responsive/responsive_layout.dart';
import '../../../core/settings/settings_controller.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_svg_icon.dart';

/// First-launch onboarding screen asking the user to choose their preferred
/// experience mode (`Simple`, `Completa`, or `Personalizada`).
class ModeSelectionScreen extends StatefulWidget {
  const ModeSelectionScreen({
    super.key,
    this.controller,
    this.onCompleted,
  });

  /// Optional controller override for testing.
  final SettingsController? controller;

  /// Optional callback invoked after the selected mode has been persisted.
  final VoidCallback? onCompleted;

  @override
  State<ModeSelectionScreen> createState() => _ModeSelectionScreenState();
}

class _ModeSelectionScreenState extends State<ModeSelectionScreen> {
  late final SettingsController _controller;
  ExperienceMode? _selectedMode;
  final Set<FeatureCategory> _selectedCategories = <FeatureCategory>{};
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? SettingsController.instance;
  }

  Future<void> _confirmSelection() async {
    final mode = _selectedMode;
    if (mode == null || _isSaving) return;

    setState(() {
      _isSaving = true;
    });

    await _controller.applyExperienceMode(
      mode,
      customCategories: mode == ExperienceMode.custom
          ? _selectedCategories
          : null,
      markOnboardingComplete: true,
    );

    if (!mounted) return;
    setState(() {
      _isSaving = false;
    });
    widget.onCompleted?.call();
  }

  String _modeIcon(ExperienceMode mode) => switch (mode) {
        ExperienceMode.simple => 'restaurant',
        ExperienceMode.full => 'sparkles',
        ExperienceMode.custom => 'settings',
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final tokens = context.tokens;

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isCompact = constraints.maxWidth < Breakpoints.mobile;
            return ResponsiveContainer(
              maxWidth: Breakpoints.maxFocusedWidth,
              padding: EdgeInsets.all(isCompact ? tokens.spaceLg : tokens.spaceXl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(height: tokens.spaceSm),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: colorScheme.primaryContainer,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: AppSvgIcon(
                                  assetName: 'restaurant',
                                  size: 24,
                                  color: colorScheme.onPrimaryContainer,
                                ),
                              ),
                              SizedBox(width: tokens.spaceMd),
                              Expanded(
                                child: Text(
                                  'Food Friend',
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: tokens.spaceLg + 4),
                          Semantics(
                            header: true,
                            child: Text(
                              'Elige cómo quieres usar la aplicación',
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Selecciona un modo inicial. Podrás activar o desactivar cualquier función cuando quieras en Configuración.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          SizedBox(height: tokens.spaceLg + 4),
                          for (final mode in ExperienceMode.values) ...[
                            _buildModeCard(context, mode),
                            SizedBox(height: tokens.spaceMd),
                          ],
                          AnimatedSwitcher(
                            duration: AppMotion.duration(context),
                            child: _selectedMode == ExperienceMode.custom
                                ? Padding(
                                    key: const ValueKey('custom_categories_panel'),
                                    padding: EdgeInsets.only(
                                      top: tokens.spaceXs,
                                      bottom: tokens.spaceMd,
                                    ),
                                    child: _buildCustomCategoriesCard(context),
                                  )
                                : const SizedBox.shrink(),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: tokens.spaceMd),
                  FilledButton(
                    onPressed: _selectedMode == null || _isSaving
                        ? null
                        : _confirmSelection,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: _isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Continuar'),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildModeCard(BuildContext context, ExperienceMode mode) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final tokens = context.tokens;
    final isSelected = _selectedMode == mode;

    return Semantics(
      inMutuallyExclusiveGroup: true,
      selected: isSelected,
      button: true,
      label: '${mode.label}. ${mode.description}',
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: AppMotion.duration(context, AppMotion.fast),
        decoration: BoxDecoration(
          color: isSelected
              ? colorScheme.primaryContainer.withValues(alpha: 0.45)
              : colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(tokens.radiusLg),
          border: Border.all(
            color: isSelected
                ? colorScheme.primary
                : tokens.subtleCardBorder,
            width: isSelected ? 1.8 : 1,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(tokens.radiusLg),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              setState(() {
                _selectedMode = mode;
              });
            },
            child: Padding(
              padding: EdgeInsets.all(tokens.spaceLg),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? colorScheme.primary
                          : colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(tokens.radiusMd),
                    ),
                    child: AppSvgIcon(
                      assetName: _modeIcon(mode),
                      size: 22,
                      color: isSelected
                          ? colorScheme.onPrimary
                          : colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          mode.label,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: tokens.spaceXs),
                        Text(
                          mode.description,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: tokens.spaceSm),
                  AppSvgIcon(
                    assetName: isSelected ? 'check_circle' : 'circle',
                    size: 22,
                    color: isSelected
                        ? colorScheme.primary
                        : colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCustomCategoriesCard(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final tokens = context.tokens;

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: colorScheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(tokens.radiusLg),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: tokens.spaceSm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                tokens.spaceLg,
                tokens.spaceSm,
                tokens.spaceLg,
                tokens.spaceXs,
              ),
              child: Semantics(
                header: true,
                child: Text(
                  'Categorías opcionales',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            for (int i = 0; i < FeatureCategory.values.length; i++) ...[
              if (i > 0) const Divider(height: 1, indent: 16, endIndent: 16),
              _buildCategoryTile(context, FeatureCategory.values[i]),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryTile(BuildContext context, FeatureCategory category) {
    final colorScheme = Theme.of(context).colorScheme;
    final isEnabled = _selectedCategories.contains(category);

    return SwitchListTile(
      secondary: AppSvgIcon(
        assetName: category.iconName,
        size: 20,
        color: colorScheme.primary,
      ),
      title: Text(category.label),
      subtitle: Text(category.description),
      value: isEnabled,
      onChanged: (value) {
        setState(() {
          if (value) {
            _selectedCategories.add(category);
          } else {
            _selectedCategories.remove(category);
          }
        });
      },
    );
  }
}
