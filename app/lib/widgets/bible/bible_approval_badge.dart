import 'package:flutter_app_fundamentals/flutter_app_fundamentals.dart';
import 'package:material_ui/material_ui.dart';
import '../../logic/bible_translation_info.dart';

class BibleApprovalBadge extends StatelessWidget {
  final BibleApprovalStatus status;

  const BibleApprovalBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = theme.semanticColors;
    switch (status) {
      case BibleApprovalStatus.imprimatur:
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: semantic.successContainer,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: semantic.success.withValues(alpha: 0.4)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.check_circle, size: 14, color: semantic.success),
              const SizedBox(width: 4),
              Text(
                '✓ Imprimatur',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: semantic.onSuccessContainer,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        );
      case BibleApprovalStatus.noImprimatur:
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: semantic.warningContainer,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: semantic.warning.withValues(alpha: 0.4)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.info_outline, size: 14, color: semantic.warning),
              const SizedBox(width: 4),
              Text(
                '✗ No Imprimatur',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: semantic.onWarningContainer,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        );
      case BibleApprovalStatus.canonicalSourceText:
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: theme.colorScheme.tertiaryContainer,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: theme.colorScheme.tertiary.withValues(alpha: 0.4),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.account_balance,
                size: 14,
                color: theme.colorScheme.onTertiaryContainer,
              ),
              const SizedBox(width: 4),
              Text(
                '🏛️ Canonical Source',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onTertiaryContainer,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        );
    }
  }
}
