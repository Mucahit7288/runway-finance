import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/theme_colors.dart';
import '../../../../core/utils/calculation_utils.dart';
import '../../../transactions/providers/account_provider.dart';
import '../../providers/capital_provider.dart';

/// Dashboard bakiye görünürlüğü (Gizle / Göster)
final dashboardBalanceVisibleProvider = StateProvider<bool>((ref) => true);

/// Ana sayfa Toplam Varlık ve kompakt Nakit Akışı kartı.
class HeroBalanceCard extends ConsumerWidget {
  final CapitalState capitalState;

  const HeroBalanceCard({
    super.key,
    required this.capitalState,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isVisible = ref.watch(dashboardBalanceVisibleProvider);
    final accounts = ref.watch(accountsProvider);
    final totalAccountsBalance = ref.watch(totalAccountsBalanceProvider);

    final totalAsset = accounts.isNotEmpty
        ? totalAccountsBalance
        : capitalState.remainingCapital;

    final monthlyGrowth = capitalState.totalCapital > 0
        ? ((capitalState.totalCapital - capitalState.totalSpentAllTime) /
                capitalState.totalCapital *
                100)
            .clamp(0.0, 99.0)
        : 0.0;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color:
              context.isDark ? context.borderSubtle : AppColors.surfaceVariant,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Üst başlık + Gizle/Göster kontrolü
          Row(
            children: [
              Expanded(
                child: Text(
                  'TOPLAM VARLIK',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.9,
                    color: context.textMuted,
                  ),
                ),
              ),
              Semantics(
                button: true,
                label: isVisible ? 'Bakiyeyi gizle' : 'Bakiyeyi göster',
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      ref
                          .read(dashboardBalanceVisibleProvider.notifier)
                          .state = !isVisible;
                    },
                    child: ConstrainedBox(
                      constraints:
                          const BoxConstraints(minWidth: 48, minHeight: 48),
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: context.surfaceLowColor,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isVisible
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                size: 14,
                                color: context.textMuted,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                isVisible ? 'Gizle' : 'Göster',
                                maxLines: 1,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: context.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),

          // Ana Bakiye + Aylık Değişim Rozeti
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    isVisible
                        ? CalculationUtils.formatCurrency(totalAsset)
                        : '₺ ••••••••',
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.8,
                      color: context.textPrimary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
              if (capitalState.totalCapital > 0) ...[
                const SizedBox(width: 8),
                Flexible(
                  flex: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: context.isDark
                          ? context.accentGreen.withValues(alpha: 0.18)
                          : AppColors.secondaryFixed,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.trending_up,
                          size: 14,
                          color: context.textPrimary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isVisible
                              ? '+%${monthlyGrowth.toStringAsFixed(1)} bu ay'
                              : '+%•• bu ay',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: context.textPrimary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),

          const SizedBox(height: 2),
          Text(
            accounts.isNotEmpty
                ? '${accounts.length} aktif hesap bakiyesi toplamı'
                : 'Kullanılabilir toplam nakit ve sermaye',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              color: context.textMuted,
            ),
          ),

          const SizedBox(height: 14),
          Divider(
            height: 1,
            color: context.isDark
                ? context.borderSubtle
                : AppColors.surfaceVariant,
          ),
          const SizedBox(height: 12),

          // Entegre Kompakt Nakit Akışı Şeridi (↓ Gelir | ↑ Gider)
          Row(
            children: [
              Expanded(
                child: _CashFlowCell(
                  icon: Icons.arrow_downward,
                  iconColor: context.accentGreen,
                  iconBg: context.isDark
                      ? context.accentGreen.withValues(alpha: 0.16)
                      : AppColors.secondaryFixed.withValues(alpha: 0.45),
                  label: 'Gelir / Sermaye',
                  value: isVisible
                      ? CalculationUtils.formatCurrency(
                          capitalState.totalCapital,
                        )
                      : '••••',
                  valueColor: context.accentGreen,
                ),
              ),
              Container(
                width: 1,
                height: 28,
                margin: const EdgeInsets.symmetric(horizontal: 10),
                color: context.isDark
                    ? context.borderSubtle
                    : AppColors.surfaceVariant,
              ),
              Expanded(
                child: _CashFlowCell(
                  icon: Icons.arrow_upward,
                  iconColor: context.accentRed,
                  iconBg: context.isDark
                      ? context.accentRed.withValues(alpha: 0.16)
                      : AppColors.errorContainer,
                  label: 'Bu Ay Gider',
                  value: isVisible
                      ? CalculationUtils.formatCurrency(
                          capitalState.currentMonthTotalExpense,
                        )
                      : '••••',
                  valueColor: context.textPrimary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CashFlowCell extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String label;
  final String value;
  final Color valueColor;

  const _CashFlowCell({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.label,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: iconBg,
          ),
          child: Icon(icon, size: 14, color: iconColor),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  color: context.textMuted,
                ),
              ),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: valueColor,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
