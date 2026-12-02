import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/theme_colors.dart';
import '../../../../core/utils/calculation_utils.dart';
import '../../../ai_advisor/presentation/ai_advisor_screen.dart';
import '../../providers/capital_provider.dart';

/// Tek satırlık kompakt AI finansal içgörü kapsülü — dokununca AiAdvisorScreen'e gider.
class SmartInsightPill extends StatelessWidget {
  final CapitalState capitalState;

  const SmartInsightPill({
    super.key,
    required this.capitalState,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final monthlyExpense = capitalState.currentMonthTotalExpense;
    final monthlyLimit = capitalState.monthlySpendingLimit;
    final dailySpent = capitalState.todayTotalExpense;
    final dailyLimit = capitalState.dailySpendingLimit;

    final impulsiveCount = capitalState.recentTransactions
        .where((t) => t.date.hour >= 0 && t.date.hour < 5)
        .length;

    final catSums = <String, double>{};
    for (final tx in capitalState.recentTransactions) {
      if (tx.date.year == now.year && tx.date.month == now.month) {
        catSums[tx.category] = (catSums[tx.category] ?? 0.0) + tx.amount;
      }
    }
    String? topCategory;
    double topCategoryAmount = 0.0;
    catSums.forEach((cat, amt) {
      if (amt > topCategoryAmount) {
        topCategoryAmount = amt;
        topCategory = cat;
      }
    });

    final String summary;
    final IconData icon;
    final Color accentColor;

    if (impulsiveCount > 0) {
      summary =
          'Gece 00:00–05:00 arası $impulsiveCount dürtüsel harcama tespit edildi';
      icon = Icons.nightlight_outlined;
      accentColor = context.accentRed;
    } else if (dailyLimit > 0 && dailySpent >= dailyLimit) {
      summary =
          'Günlük limit aşıldı (${CalculationUtils.formatCurrency(dailySpent)})';
      icon = Icons.warning_amber_rounded;
      accentColor = context.accentRed;
    } else if (dailyLimit > 0 && dailySpent >= dailyLimit * 0.8) {
      final pct = ((dailySpent / dailyLimit) * 100).toStringAsFixed(0);
      summary = 'Günlük limitin %$pct\'ine ulaşıldı';
      icon = Icons.offline_bolt_outlined;
      accentColor =
          context.isDark ? AppColors.warning : AppColors.onWarningContainer;
    } else if (monthlyLimit > 0 && monthlyExpense >= monthlyLimit) {
      summary =
          'Aylık bütçe limiti aşıldı (${CalculationUtils.formatCurrency(monthlyExpense)})';
      icon = Icons.report_problem_outlined;
      accentColor = context.accentRed;
    } else if (topCategory != null && topCategoryAmount > 0) {
      summary =
          'Bu ay en yüksek kategori: $topCategory (${CalculationUtils.formatCurrency(topCategoryAmount)})';
      icon = Icons.auto_awesome;
      accentColor = context.accentGreen;
    } else if (capitalState.totalCapital > 0 &&
        monthlyExpense < capitalState.totalCapital * 0.5) {
      final savings = capitalState.totalCapital - monthlyExpense;
      summary =
          '${CalculationUtils.formatCurrency(savings)} birikime aktarılabilir';
      icon = Icons.lightbulb_outline;
      accentColor = context.accentGreen;
    } else {
      summary = 'Harcamalarınız bütçe limitleriniz dahilinde dengeli';
      icon = Icons.verified_user_outlined;
      accentColor = context.accentGreen;
    }

    return Semantics(
      button: true,
      label: 'AI Finansal Öneri: $summary',
      child: Material(
        color: context.cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: accentColor.withValues(alpha: 0.28)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            HapticFeedback.selectionClick();
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AiAdvisorScreen()),
            );
          },
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, size: 17, color: accentColor),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      summary,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: context.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: context.surfaceLowColor,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'AI',
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: context.textMuted,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.chevron_right,
                    size: 18,
                    color: context.textMuted,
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
