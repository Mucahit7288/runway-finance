import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/theme_colors.dart';
import '../../../transactions/presentation/add_transaction_screen.dart';
import 'ai_quick_entry_sheet.dart';

/// 4'lü dikey hızlı aksiyon satırı: Para Ekle, Gider Ekle, Transfer, Sesli / AI.
class DashboardQuickActionsRow extends ConsumerWidget {
  const DashboardQuickActionsRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      children: [
        Expanded(
          child: _QuickActionTile(
            label: 'Para Ekle',
            icon: Icons.add,
            isPrimary: true,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const AddTransactionScreen(
                  initialType: TxType.income,
                ),
                fullscreenDialog: true,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _QuickActionTile(
            label: 'Gider Ekle',
            icon: Icons.remove,
            isPrimary: false,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const AddTransactionScreen(
                  initialType: TxType.expense,
                ),
                fullscreenDialog: true,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _QuickActionTile(
            label: 'Transfer',
            icon: Icons.swap_horiz,
            isPrimary: false,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const AddTransactionScreen(
                  initialType: TxType.transfer,
                ),
                fullscreenDialog: true,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _QuickActionTile(
            label: 'Sesli / AI',
            icon: Icons.mic_none_outlined,
            isPrimary: false,
            onTap: () => AiQuickEntrySheet.show(context, ref),
          ),
        ),
      ],
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isPrimary;
  final VoidCallback onTap;

  const _QuickActionTile({
    required this.label,
    required this.icon,
    required this.isPrimary,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = isPrimary
        ? (context.isDark ? const Color(0xFF059669) : context.primaryButtonBg)
        : context.cardColor;
    final fgColor = isPrimary
        ? (context.isDark ? Colors.white : context.primaryButtonFg)
        : context.textPrimary;
    final iconCircleBg = isPrimary
        ? (context.isDark
            ? Colors.white.withValues(alpha: 0.16)
            : context.primaryButtonFg.withValues(alpha: 0.14))
        : context.surfaceLowColor;

    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: bgColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: isPrimary
              ? BorderSide.none
              : BorderSide(
                  color: context.isDark
                      ? context.borderSubtle
                      : AppColors.surfaceVariant,
                ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            HapticFeedback.lightImpact();
            onTap();
          },
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 72),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: iconCircleBg,
                    ),
                    child: Icon(icon, size: 18, color: fgColor),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: fgColor,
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
