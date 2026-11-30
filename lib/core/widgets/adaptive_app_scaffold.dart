import 'package:flutter/material.dart';
import '../responsive/responsive_layout.dart';
import '../settings/settings_controller.dart';
import 'app_navigation_drawer.dart';
import 'app_svg_icon.dart';

/// Core top-level destinations surfaced in the adaptive [NavigationBar] (mobile)
/// and [NavigationRail] (tablet/desktop). Concise labels avoid collisions with
/// detailed card headings and drawer labels.
const List<({AppDestination destination, String label, String iconName})>
    _kPrimaryNavItems = [
  (destination: AppDestination.home, label: 'Inicio', iconName: 'home'),
  (
    destination: AppDestination.availableIngredients,
    label: 'Despensa',
    iconName: 'restaurant',
  ),
  (
    destination: AppDestination.recipeSuggestions,
    label: 'Recetas',
    iconName: 'sparkles',
  ),
  (
    destination: AppDestination.shoppingList,
    label: 'Compras',
    iconName: 'shopping_cart',
  ),
];

/// Adaptive Material 3 application scaffold.
/// - Preserves [AppNavigationDrawer] and [AppBar] for full destination access.
/// - Renders a [NavigationRail] alongside the body on medium/expanded viewports
///   (`>= 600px`) when [showNavigationRail] (or [showBottomNavigation] by default)
///   is enabled.
/// - Renders a [NavigationBar] at the bottom on compact viewports (`< 600px`)
///   when [showBottomNavigation] is enabled and [bottomNavigationBar] is null.
class AdaptiveAppScaffold extends StatelessWidget {
  const AdaptiveAppScaffold({
    super.key,
    required this.body,
    this.appBar,
    this.currentDestination,
    this.settingsSection,
    this.isSettingsScreen = false,
    this.floatingActionButton,
    this.bottomNavigationBar,
    this.showBottomNavigation = false,
    this.showNavigationRail,
    this.onDestinationSelected,
  });

  final PreferredSizeWidget? appBar;
  final Widget body;
  final AppDestination? currentDestination;
  final SettingsSection? settingsSection;
  final bool isSettingsScreen;
  final Widget? floatingActionButton;
  final Widget? bottomNavigationBar;
  final bool showBottomNavigation;
  final bool? showNavigationRail;

  /// Optional custom handler when a primary nav item is tapped (useful for
  /// switching tabs in-place without pushing a new route).
  final ValueChanged<AppDestination>? onDestinationSelected;

  int? get _selectedPrimaryIndex {
    final current = currentDestination;
    if (current == null) return null;
    for (int i = 0; i < _kPrimaryNavItems.length; i++) {
      if (_kPrimaryNavItems[i].destination == current) return i;
    }
    return null;
  }

  void _handleSelect(BuildContext context, int index) {
    final target = _kPrimaryNavItems[index].destination;
    if (onDestinationSelected != null) {
      onDestinationSelected!(target);
      return;
    }
    navigateToAppDestination(
      context,
      target,
      currentDestination: currentDestination,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final selectedIndex = _selectedPrimaryIndex;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isMediumOrExpanded = constraints.maxWidth >= Breakpoints.mobile;
        final effectiveShowRail = showNavigationRail ?? showBottomNavigation;
        final renderRail = effectiveShowRail && isMediumOrExpanded;
        final renderBottomBar = bottomNavigationBar == null &&
            showBottomNavigation &&
            !isMediumOrExpanded;

        return Scaffold(
          drawer: AppNavigationDrawer(
            currentDestination: currentDestination,
            settingsSection: settingsSection,
            isSettingsScreen: isSettingsScreen,
          ),
          appBar: appBar,
          floatingActionButton: floatingActionButton,
          bottomNavigationBar: bottomNavigationBar ??
              (renderBottomBar
                  ? NavigationBar(
                      selectedIndex: selectedIndex ?? 0,
                      onDestinationSelected: (idx) =>
                          _handleSelect(context, idx),
                      destinations: [
                        for (final item in _kPrimaryNavItems)
                          NavigationDestination(
                            icon: AppSvgIcon(
                              assetName: item.iconName,
                              size: 20,
                              color: colorScheme.onSurfaceVariant,
                            ),
                            selectedIcon: AppSvgIcon(
                              assetName: item.iconName,
                              size: 20,
                              color: colorScheme.onPrimaryContainer,
                            ),
                            label: item.label,
                          ),
                      ],
                    )
                  : null),
          body: renderRail
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildScrollableRail(context, colorScheme, selectedIndex),
                    const VerticalDivider(width: 1),
                    Expanded(child: body),
                  ],
                )
              : body,
        );
      },
    );
  }

  Widget _buildScrollableRail(
    BuildContext context,
    ColorScheme colorScheme,
    int? selectedIndex,
  ) {
    final rail = NavigationRail(
      selectedIndex: selectedIndex,
      onDestinationSelected: (idx) => _handleSelect(context, idx),
      destinations: [
        for (final item in _kPrimaryNavItems)
          NavigationRailDestination(
            icon: AppSvgIcon(
              assetName: item.iconName,
              size: 20,
              color: colorScheme.onSurfaceVariant,
            ),
            selectedIcon: AppSvgIcon(
              assetName: item.iconName,
              size: 20,
              color: colorScheme.onPrimaryContainer,
            ),
            label: Text(item.label),
          ),
      ],
    );

    return SafeArea(
      right: false,
      child: LayoutBuilder(
        builder: (context, railConstraints) {
          if (railConstraints.maxHeight >= 320) {
            return rail;
          }
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: railConstraints.maxHeight),
              child: IntrinsicHeight(child: rail),
            ),
          );
        },
      ),
    );
  }
}
