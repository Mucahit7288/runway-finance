import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/theme_colors.dart';
import '../../../../core/utils/calculation_utils.dart';
import '../../../../services/smart_notification_service.dart';
import '../../../../widgets/voice_command_sheet.dart';
import '../../../debts/presentation/debts_screen.dart';
import '../../../debts/providers/debts_provider.dart';
import '../../../subscriptions/providers/subscriptions_provider.dart';
import '../../providers/account_provider.dart';
import '../account_detail_screen.dart';

/// Hesaplar & Varlıklar bölümü — dinamik CRUD listesi ve boş durum görünümü.
class WalletAccountsSection extends ConsumerWidget {
  final VoidCallback onAddAccount;
  final ValueChanged<AccountItem> onEditAccount;
  final ValueChanged<AccountItem> onDeleteAccount;

  const WalletAccountsSection({
    super.key,
    required this.onAddAccount,
    required this.onEditAccount,
    required this.onDeleteAccount,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accounts = ref.watch(accountsProvider);
    final borderColor =
        context.isDark ? context.borderSubtle : AppColors.surfaceVariant;
    final emptyCircleBg = context.isDark
        ? context.surfaceMidColor
        : AppColors.surfaceContainerHigh;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Hesaplar & Varlıklar',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.3,
                    color: context.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                tooltip: 'Sesle hesap ekle',
                icon: Icon(
                  Icons.mic_none_outlined,
                  size: 20,
                  color: context.accentGreen,
                ),
                onPressed: () => VoiceCommandSheet.show(context, ref),
              ),
              if (accounts.isNotEmpty)
                TextButton.icon(
                  style: TextButton.styleFrom(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    foregroundColor: context.accentGreen,
                  ),
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text(
                    'Hesap Ekle',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onPressed: onAddAccount,
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        if (accounts.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
            decoration: BoxDecoration(
              color: context.cardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: borderColor.withValues(alpha: 0.65),
              ),
            ),
            child: Column(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: emptyCircleBg,
                  ),
                  child: Icon(
                    Icons.account_balance_wallet_outlined,
                    size: 24,
                    color: context.textMuted,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Henüz hesap eklenmedi',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: context.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Banka hesabı, kredi kartı veya nakit cüzdanınızı ekleyerek bakiyelerinizi yönetin.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    color: context.textMuted,
                  ),
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: context.textPrimary,
                    side: BorderSide(color: context.borderSubtle),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('İlk Hesabını Ekle'),
                  onPressed: onAddAccount,
                ),
              ],
            ),
          )
        else ...[
          SizedBox(
            height: 122,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: accounts.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (ctx, i) {
                final acc = accounts[i];
                final baseHex = SmartNotificationService.resolveAccountColorHex(
                  acc.name,
                  acc.type,
                  i,
                );
                final hexVal = int.tryParse(
                  'FF${baseHex.replaceAll('#', '')}',
                  radix: 16,
                );
                final baseColor = Color(hexVal ?? 0xFF059669);
                final darkColor = Color.lerp(baseColor, Colors.black, 0.42)!;

                return Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(22),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(22),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      final accountInfo = AccountInfo(
                        accountId: acc.id,
                        bankName: acc.name,
                        accountType: acc.type,
                        iban: acc.iban ?? '',
                        balance: acc.balance,
                        icon: acc.icon,
                        isActive: acc.isActive,
                        recentTransactions: const [],
                      );
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              AccountDetailScreen(account: accountInfo),
                        ),
                      );
                    },
                    child: Container(
                      width: 210,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [darkColor, baseColor],
                        ),
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: [
                          BoxShadow(
                            color: baseColor.withValues(alpha: 0.24),
                            blurRadius: 12,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  acc.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Icon(
                                acc.icon,
                                size: 17,
                                color: Colors.white.withValues(alpha: 0.85),
                              ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                acc.type,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.white.withValues(alpha: 0.78),
                                ),
                              ),
                              const SizedBox(height: 2),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  CalculationUtils.formatCurrency(acc.balance),
                                  maxLines: 1,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    fontFeatures: [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: context.cardColor,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: context.cardBorder),
              boxShadow: [
                BoxShadow(
                  color: Colors.black
                      .withValues(alpha: context.isDark ? 0.14 : 0.025),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Column(
                children: accounts.asMap().entries.map((entry) {
                  final i = entry.key;
                  final acc = entry.value;
                  final isLast = i == accounts.length - 1;
                  return WalletAccountTile(
                    key: ValueKey(acc.id),
                    account: acc,
                    isLast: isLast,
                    onEdit: () => onEditAccount(acc),
                    onDelete: () => onDeleteAccount(acc),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Tekil hesap satırı — bakiye, tür/IBAN özeti ve düzenle/sil menüsü.
class WalletAccountTile extends StatelessWidget {
  final AccountItem account;
  final bool isLast;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const WalletAccountTile({
    super.key,
    required this.account,
    required this.isLast,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final subtitleText = account.iban != null && account.iban!.isNotEmpty
        ? '${account.type} · ${account.iban}'
        : account.type;
    final dividerColor =
        context.isDark ? context.borderSubtle : AppColors.surfaceVariant;
    final redColor = context.accentRed;

    return Column(
      children: [
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              HapticFeedback.selectionClick();
              final accountInfo = AccountInfo(
                accountId: account.id,
                bankName: account.name,
                accountType: account.type,
                iban: account.iban ?? '',
                balance: account.balance,
                icon: account.icon,
                isActive: account.isActive,
                recentTransactions: const [],
              );
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => AccountDetailScreen(account: accountInfo),
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: context.surfaceMidColor,
                    ),
                    child:
                        Icon(account.icon, size: 20, color: context.textPrimary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          account.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: context.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          subtitleText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: context.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    flex: 2,
                    child: Text(
                      CalculationUtils.formatCurrency(account.balance),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: context.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 2),
                  PopupMenuButton<String>(
                    icon: Icon(
                      Icons.more_vert,
                      size: 18,
                      color: Theme.of(context).colorScheme.outline,
                    ),
                    tooltip: 'Hesap İşlemleri',
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    onSelected: (val) {
                      if (val == 'edit') {
                        onEdit();
                      } else if (val == 'delete') {
                        onDelete();
                      }
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.edit_outlined, size: 16),
                            SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                'Düzenle',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.delete_outline,
                                size: 16, color: redColor),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                'Sil',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: redColor),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        if (!isLast)
          Divider(
            height: 1,
            indent: 66,
            color: dividerColor,
          ),
      ],
    );
  }
}

/// Borçlar ve Taksitler bölümü — toplam özeti, yönetim bağlantısı ve kart listesi.
class WalletDebtsSection extends ConsumerWidget {
  const WalletDebtsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final debtsState = ref.watch(debtsProvider);
    final subsState = ref.watch(subscriptionsProvider);
    final remaining = debtsState.totalPayable > 0
        ? debtsState.totalPayable
        : subsState.remainingThisMonth;
    final borderColor =
        context.isDark ? context.borderSubtle : AppColors.surfaceVariant;
    final emptyCircleBg = context.isDark
        ? context.surfaceMidColor
        : AppColors.surfaceContainerHigh;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Borçlar ve Taksitler',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.3,
                    color: context.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        'Toplam: ${CalculationUtils.formatCurrency(remaining)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontFeatures: const [FontFeature.tabularFigures()],
                          color: context.textMuted,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Semantics(
                      button: true,
                      label: 'Borçları ve taksitleri yönet',
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () {
                            HapticFeedback.lightImpact();
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const DebtsScreen(),
                              ),
                            );
                          },
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minWidth: 48,
                              minHeight: 48,
                            ),
                            child: Center(
                              widthFactor: 1,
                              heightFactor: 1,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: context.surfaceLowColor,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: borderColor.withValues(alpha: 0.6),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'Yönet',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: context.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(width: 2),
                                    Icon(
                                      Icons.chevron_right,
                                      size: 14,
                                      color: context.textPrimary,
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
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        if (debtsState.items.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
            decoration: BoxDecoration(
              color: context.cardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: borderColor.withValues(alpha: 0.65),
              ),
            ),
            child: Column(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: emptyCircleBg,
                  ),
                  child: Icon(
                    Icons.credit_card_off_outlined,
                    size: 22,
                    color: context.textMuted,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Kayıtlı borç veya taksit yok',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: context.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Borç ve taksitlerinizi \'Yönet\' butonuna basarak ekleyebilirsiniz.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    color: context.textMuted,
                  ),
                ),
              ],
            ),
          )
        else
          Column(
            children: debtsState.items.map((debt) {
              final settledBg = context.isDark
                  ? context.accentGreen.withValues(alpha: 0.18)
                  : AppColors.secondaryContainer;
              final activeBg = context.isDark
                  ? context.accentRed.withValues(alpha: 0.18)
                  : AppColors.errorContainer;

              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: WalletDebtCard(
                  key: ValueKey(debt.id),
                  icon: debt.isDebt
                      ? Icons.credit_score_outlined
                      : Icons.savings_outlined,
                  title: debt.personName,
                  subtitle: debt.isDebt ? 'Borcum Var' : 'Alacağım Var',
                  badge: debt.isSettled ? 'Kapandı' : 'Aktif',
                  badgeColor:
                      debt.isSettled ? context.accentGreen : context.accentRed,
                  badgeBg: debt.isSettled ? settledBg : activeBg,
                  progressPercent: debt.isSettled ? 1.0 : 0.5,
                  progressColor:
                      debt.isSettled ? context.accentGreen : context.accentRed,
                  leftLabel: debt.dueDate != null
                      ? 'Vade: ${debt.dueDate!.day}.${debt.dueDate!.month}.${debt.dueDate!.year}'
                      : 'Vadesiz',
                  rightLabel: CalculationUtils.formatCurrency(debt.amount),
                  rightLabelBold: true,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const DebtsScreen(),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
      ],
    );
  }
}

/// Tekil borç/taksit kartı — durum rozeti, ilerleme çubuğu ve vade/tutar alt satırı.
class WalletDebtCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String badge;
  final Color badgeColor;
  final Color badgeBg;
  final double progressPercent;
  final Color progressColor;
  final String leftLabel;
  final String rightLabel;
  final bool rightLabelBold;
  final VoidCallback? onTap;

  const WalletDebtCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.badgeColor,
    required this.badgeBg,
    required this.progressPercent,
    required this.progressColor,
    required this.leftLabel,
    required this.rightLabel,
    this.rightLabelBold = true,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor =
        context.isDark ? context.borderSubtle : AppColors.surfaceVariant;
    final progressBg = context.isDark
        ? context.surfaceMidColor
        : AppColors.surfaceContainerHigh;

    return Container(
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: borderColor.withValues(alpha: 0.55),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap != null
              ? () {
                  HapticFeedback.selectionClick();
                  onTap!();
                }
              : null,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: context.surfaceMidColor,
                      ),
                      child: Icon(icon, size: 20, color: context.textPrimary),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: context.textPrimary,
                            ),
                          ),
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: context.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      fit: FlexFit.loose,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 3),
                        decoration: BoxDecoration(
                          color: badgeBg,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          badge,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: badgeColor,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: progressPercent.clamp(0.0, 1.0),
                    minHeight: 6,
                    backgroundColor: progressBg,
                    valueColor: AlwaysStoppedAnimation<Color>(progressColor),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        leftLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: context.textMuted,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        rightLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: TextStyle(
                          fontSize: rightLabelBold ? 14 : 11,
                          fontWeight:
                              rightLabelBold ? FontWeight.w600 : FontWeight.normal,
                          fontFeatures: const [FontFeature.tabularFigures()],
                          color: context.textPrimary,
                        ),
                      ),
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
