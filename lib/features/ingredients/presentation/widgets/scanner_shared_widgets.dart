import 'package:flutter/material.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_svg_icon.dart';

/// Shared loading view for AI fridge and receipt photo scanners.
class ScannerLoadingView extends StatelessWidget {
  const ScannerLoadingView({
    super.key,
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final tokens = context.tokens;

    return Center(
      child: Padding(
        padding: EdgeInsets.all(tokens.spaceXl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              color: colorScheme.primary,
              strokeWidth: 3,
            ),
            SizedBox(height: tokens.spaceXl),
            Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: tokens.spaceSm),
            Text(
              subtitle,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

/// Shared error state view for AI fridge and receipt photo scanners.
class ScannerErrorView extends StatelessWidget {
  const ScannerErrorView({
    super.key,
    required this.iconName,
    required this.title,
    required this.message,
    required this.onRetry,
    required this.onManualEntry,
  });

  final String iconName;
  final String title;
  final String message;
  final VoidCallback onRetry;
  final VoidCallback onManualEntry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final tokens = context.tokens;

    return Center(
      child: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(tokens.spaceLg),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AppSvgIcon(
                  assetName: iconName,
                  size: 64,
                  color: colorScheme.error,
                ),
                SizedBox(height: tokens.spaceLg),
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                SizedBox(height: tokens.spaceMd),
                Text(
                  message,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: tokens.spaceXl),
                Wrap(
                  spacing: tokens.spaceMd,
                  runSpacing: tokens.spaceMd,
                  alignment: WrapAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      onPressed: onRetry,
                      icon: AppSvgIcon(
                        assetName: 'refresh',
                        size: 18,
                        color: colorScheme.primary,
                      ),
                      label: const Text('Reintentar'),
                    ),
                    FilledButton.icon(
                      onPressed: onManualEntry,
                      icon: AppSvgIcon(
                        assetName: 'edit',
                        size: 18,
                        color: colorScheme.onPrimary,
                      ),
                      label: const Text('Ingresar manualmente'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Shared bottom confirmation bar wrapped in [SafeArea] and constrained for
/// desktop/tablet viewports.
class ScannerBottomConfirmBar extends StatelessWidget {
  const ScannerBottomConfirmBar({
    super.key,
    required this.selectedCount,
    required this.onConfirm,
  });

  final int selectedCount;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return SafeArea(
      top: false,
      child: Container(
        padding: EdgeInsets.all(tokens.spaceLg),
        decoration: BoxDecoration(
          color: colorScheme.surface,
          border: Border(
            top: BorderSide(color: colorScheme.outlineVariant),
          ),
        ),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: selectedCount > 0 ? onConfirm : null,
                icon: AppSvgIcon(
                  assetName: 'check',
                  size: 18,
                  color: selectedCount > 0
                      ? colorScheme.onPrimary
                      : colorScheme.onSurface.withValues(alpha: 0.38),
                ),
                label: Text('Agregar seleccionados ($selectedCount)'),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
