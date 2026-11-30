import 'package:flutter/material.dart';
import '../../../../core/theme/app_tokens.dart';

/// Compact badge shown only for uncertain scanned items (`medium` / `low`
/// confidence) in photo and receipt scanners. High-confidence items render
/// nothing to keep the checklist uncluttered.
class ScanConfidenceBadge extends StatelessWidget {
  const ScanConfidenceBadge({
    super.key,
    required this.confidence,
    this.compact = false,
  });

  /// Normalized confidence level (`'high'`, `'medium'`, or `'low'`).
  final String confidence;

  /// Uses slightly tighter padding when placed below price on receipts.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final normalized = confidence.toLowerCase();
    if (normalized == 'high') {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final tokens = context.tokens;

    final isLow = normalized == 'low';
    final label = isLow ? 'Poco claro' : 'Por verificar';
    final tooltipMessage = isLow
        ? 'No estamos seguros de este producto; verifica que sea correcto antes de agregarlo.'
        : 'La detección no es completamente segura; confirma si corresponde al ingrediente.';

    final Color bgColor =
        isLow ? tokens.neutralBadgeContainer : tokens.warningContainer;
    final Color fgColor =
        isLow ? tokens.neutralBadge : tokens.onWarningContainer;

    return Semantics(
      button: true,
      label: '$label. Toca para ver detalles',
      child: Focus(
        child: Tooltip(
          message: tooltipMessage,
          triggerMode: TooltipTriggerMode.tap,
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 8 : 10,
              vertical: compact ? 3 : 4,
            ),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(
                compact ? tokens.radiusSm - 2 : tokens.radiusSm,
              ),
              border: Border.all(
                color: fgColor.withValues(alpha: 0.25),
              ),
            ),
            child: Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: fgColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
