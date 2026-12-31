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
        ? (context.isDark ? const Color(0xFF059669) : AppColors.heroForestDark)
        : context.cardColor;
    final fgColor = isPrimary ? Colors.white : context.textPrimary;
    final iconCircleBg = isPrimary
        ? (context.isDark
            ? Colors.white.withValues(alpha: 0.18)
            : AppColors.heroAcidLime.withValues(alpha: 0.18))
        : context.surfaceLowColor;
    final iconColor = isPrimary
        ? (context.isDark ? Colors.white : AppColors.heroAcidLime)
        : context.accentGreen;

    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: bgColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: isPrimary
              ? BorderSide.none
              : BorderSide(color: context.cardBorder),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () {
            HapticFeedback.lightImpact();
            onTap();
          },
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 74),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: iconCircleBg,
                    ),
                    child: Icon(icon, size: 18, color: iconColor),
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
