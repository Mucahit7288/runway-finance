import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/theme_colors.dart';
import '../../../../core/utils/calculation_utils.dart';
import '../../../dashboard/providers/capital_provider.dart';
import '../../../subscriptions/providers/subscriptions_provider.dart';
import '../../providers/account_provider.dart';
import '../add_transaction_screen.dart';
import 'wallet_accounts_section.dart';
import 'wallet_upcoming_section.dart';

/// Cüzdan Genel Bakış sekmesi — net varlık özeti, hesaplar, borçlar ve yaklaşan ödemeler.
class WalletOverviewTab extends ConsumerWidget {
  final VoidCallback onAddAccount;
  final ValueChanged<AccountItem> onEditAccount;
  final ValueChanged<AccountItem> onDeleteAccount;

  const WalletOverviewTab({
    super.key,
    required this.onAddAccount,
    required this.onEditAccount,
    required this.onDeleteAccount,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final capitalState = ref.watch(capitalProvider);
    final subsState = ref.watch(subscriptionsProvider);
    final accounts = ref.watch(accountsProvider);
    final totalAccountsBalance = ref.watch(totalAccountsBalanceProvider);

    // Toplam aktif varlık = Kullanıcı hesap eklediyse hesap bakiyeleri toplamı, yoksa sermaye
    final totalAsset = accounts.isNotEmpty
        ? totalAccountsBalance
        : capitalState.remainingCapital;
    final totalSubscriptionDebt = subsState.remainingThisMonth;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WalletNetWorthCard(
            totalAsset: totalAsset,
            totalDebt: totalSubscriptionDebt,
            onAddAccount: onAddAccount,
          ),
          const SizedBox(height: 22),
          WalletAccountsSection(
            onAddAccount: onAddAccount,
            onEditAccount: onEditAccount,
            onDeleteAccount: onDeleteAccount,
          ),
          const SizedBox(height: 22),
          const WalletDebtsSection(),
          const SizedBox(height: 22),
          WalletUpcomingPaymentsSection(subsState: subsState),
        ],
      ),
    );
  }
}

/// Toplam Net Varlık kartı — hero bakiye, aktif varlık rozeti ve hızlı aksiyonlar.
class WalletNetWorthCard extends StatelessWidget {
  final double totalAsset;
  final double totalDebt;
  final VoidCallback onAddAccount;

  const WalletNetWorthCard({
    super.key,
    required this.totalAsset,
    this.totalDebt = 0.0,
    required this.onAddAccount,
  });

  @override
  Widget build(BuildContext context) {
    final subtitleText = totalDebt > 0
        ? 'Toplam aktif varlıklar · Bekleyen: ${CalculationUtils.formatCurrency(totalDebt)}'
        : 'Toplam aktif varlıklar ve borç dengesi';

    final borderColor =
        context.isDark ? context.borderSubtle : AppColors.surfaceVariant;
    final badgeBg = context.isDark
        ? context.accentGreen.withValues(alpha: 0.18)
        : AppColors.secondaryFixed;
    final badgeFg = context.isDark ? context.accentGreen : AppColors.onSurface;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: borderColor.withValues(alpha: 0.55),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'TOPLAM NET VARLIK',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.8,
                    color: context.textMuted,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                fit: FlexFit.loose,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.account_balance_wallet_outlined,
                        size: 14,
                        color: badgeFg,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          'Aktif Varlık',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: badgeFg,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              CalculationUtils.formatCurrency(totalAsset),
              maxLines: 1,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 32,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.8,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: context.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitleText,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              color: context.textMuted,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: WalletQuickActionPill(
                  label: 'Yükle',
                  icon: Icons.add_circle_outline,
                  isPrimary: false,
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
                child: WalletQuickActionPill(
                  label: 'Gönder',
                  icon: Icons.arrow_outward,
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
                child: WalletQuickActionPill(
                  label: 'Kart Ekle',
                  icon: Icons.credit_card,
                  isPrimary: true,
                  onTap: onAddAccount,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Hızlı aksiyon hap butonu (Yükle / Gönder / Kart Ekle).
class WalletQuickActionPill extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isPrimary;
  final VoidCallback onTap;

  const WalletQuickActionPill({
    super.key,
    required this.label,
    required this.icon,
    this.isPrimary = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor =
        context.isDark ? context.borderSubtle : AppColors.surfaceVariant;
    final fgColor = isPrimary ? context.primaryButtonFg : context.textPrimary;

    return Material(
      color: isPrimary ? context.primaryButtonBg : context.surfaceLowColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(50),
        side: isPrimary
            ? BorderSide.none
            : BorderSide(
                color: borderColor.withValues(alpha: 0.7),
              ),
      ),
      child: InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        borderRadius: BorderRadius.circular(50),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 15,
                color: fgColor,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: fgColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
