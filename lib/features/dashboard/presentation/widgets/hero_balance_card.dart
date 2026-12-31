import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/theme_colors.dart';
import '../../../../core/utils/calculation_utils.dart';
import '../../../../core/widgets/leita_design_system.dart';
import '../../../../services/smart_notification_service.dart';
import '../../../transactions/providers/account_provider.dart';
import '../../providers/capital_provider.dart';

/// Dashboard bakiye görünürlüğü (Gizle / Göster)
final dashboardBalanceVisibleProvider = StateProvider<bool>((ref) => true);

/// Ana sayfa v3.0 Toplam Varlık ve kompakt Nakit Akışı Hero Kartı (VELTO / Wise çizgisinde).
class HeroBalanceCard extends ConsumerWidget {
  final CapitalState capitalState;

  const HeroBalanceCard({
    super.key,
    required this.capitalState,
  });

  static Color _hexToColor(String hex) {
    final cleaned = hex.replaceAll('#', '');
    final val = int.tryParse(cleaned.length == 6 ? 'FF$cleaned' : cleaned, radix: 16);
    return Color(val ?? 0xFF10B981);
  }

  static String _shortAccountName(String name) {
    final cleaned = name
        .replaceAll(RegExp(r'\s+(Hesabı|Bankası|Bankasi|Kredi Kartı|Türk)$', caseSensitive: false), '')
        .trim();
    final target = cleaned.isNotEmpty ? cleaned : name;
    return target.length > 10 ? target.substring(0, 10) : target;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isVisible = ref.watch(dashboardBalanceVisibleProvider);
    final accounts = ref.watch(accountsProvider);
    final totalAccountsBalance = ref.watch(totalAccountsBalanceProvider);

    final totalAsset = accounts.isNotEmpty
        ? totalAccountsBalance
        : capitalState.remainingCapital;

    final positiveAccounts = accounts
        .where((a) => a.isActive && a.balance > 0)
        .toList()
      ..sort((a, b) => b.balance.compareTo(a.balance));
    final positiveSum =
        positiveAccounts.fold<double>(0.0, (sum, a) => sum + a.balance);

    final monthlyGrowth = capitalState.totalCapital > 0
        ? ((capitalState.totalCapital - capitalState.totalSpentAllTime) /
                capitalState.totalCapital *
                100)
            .clamp(0.0, 99.0)
        : 0.0;

    return LeitaHeroCard(
      darkHero: true,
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
                    letterSpacing: 1.0,
                    color: context.heroMuted,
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
                          const BoxConstraints(minWidth: 48, minHeight: 36),
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: context.heroPillBg,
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
                                color: context.heroFg,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                isVisible ? 'Gizle' : 'Göster',
                                maxLines: 1,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: context.heroFg,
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
          const SizedBox(height: 6),

          // Ana Bakiye (büyük tam sayı + ince kuruş) + Aylık Değişim Rozeti
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: LeitaFormattedAmountText(
                    formattedAmount: isVisible
                        ? CalculationUtils.formatCurrency(totalAsset)
                        : '${CalculationUtils.currencySymbol} ••••••••',
                    mainFontSize: 34,
                    minorFontSize: 20,
                    color: context.heroFg,
                    minorOpacity: 0.68,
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
                      color: context.heroAccentBg,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.trending_up_rounded,
                          size: 14,
                          color: context.heroAccentFg,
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
                            fontWeight: FontWeight.w700,
                            color: context.heroAccentFg,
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

          const SizedBox(height: 6),
          if (isVisible && positiveAccounts.isNotEmpty && positiveSum > 0) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: SizedBox(
                height: 7,
                child: Row(
                  children: [
                    for (var i = 0; i < positiveAccounts.take(5).length; i++) ...[
                      if (i > 0) const SizedBox(width: 3),
                      Expanded(
                        flex: ((positiveAccounts[i].balance / positiveSum) * 100)
                            .round()
                            .clamp(6, 100),
                        child: Container(
                          color: _hexToColor(
                            SmartNotificationService.resolveAccountColorHex(
                              positiveAccounts[i].name,
                              positiveAccounts[i].type,
                              i,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 7),
            Wrap(
              spacing: 10,
              runSpacing: 4,
              children: [
                for (var i = 0; i < positiveAccounts.take(3).length; i++)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _hexToColor(
                            SmartNotificationService.resolveAccountColorHex(
                              positiveAccounts[i].name,
                              positiveAccounts[i].type,
                              i,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${_shortAccountName(positiveAccounts[i].name)} %${((positiveAccounts[i].balance / positiveSum) * 100).round().clamp(1, 100)}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: context.heroMuted,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                if (positiveAccounts.length > 3)
                  Text(
                    '+${positiveAccounts.length - 3}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: context.heroMuted,
                    ),
                  ),
              ],
            ),
          ] else
            Text(
              accounts.isNotEmpty
                  ? '${accounts.length} aktif hesap bakiyesi toplamı'
                  : 'Kullanılabilir toplam nakit ve sermaye',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: context.heroMuted,
              ),
            ),

          const SizedBox(height: 14),
          Container(
            height: 1,
            color: Colors.white.withValues(alpha: 0.12),
          ),
          const SizedBox(height: 12),

          // Entegre Kompakt Nakit Akışı Şeridi (↓ Gelir | ↑ Gider)
          Row(
            children: [
              Expanded(
                child: _CashFlowCell(
                  icon: Icons.arrow_downward_rounded,
                  iconColor: context.heroAccentFg,
                  iconBg: context.heroAccentBg,
                  label: 'Gelir / Sermaye',
                  labelColor: context.heroMuted,
                  value: isVisible
                      ? CalculationUtils.formatCurrency(
                          capitalState.totalCapital,
                        )
                      : '••••',
                  valueColor: context.heroFg,
                ),
              ),
              Container(
                width: 1,
                height: 28,
                margin: const EdgeInsets.symmetric(horizontal: 10),
                color: Colors.white.withValues(alpha: 0.12),
              ),
              Expanded(
                child: _CashFlowCell(
                  icon: Icons.arrow_upward_rounded,
                  iconColor: const Color(0xFFFCA5A5),
                  iconBg: const Color(0xFFEF4444).withValues(alpha: 0.22),
                  label: 'Bu Ay Gider',
                  labelColor: context.heroMuted,
                  value: isVisible
                      ? CalculationUtils.formatCurrency(
                          capitalState.currentMonthTotalExpense,
                        )
                      : '••••',
                  valueColor: context.heroFg,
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
  final Color labelColor;
  final String value;
  final Color valueColor;

  const _CashFlowCell({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.label,
    required this.labelColor,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: iconBg,
          ),
          child: Icon(icon, size: 15, color: iconColor),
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
                  color: labelColor,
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
