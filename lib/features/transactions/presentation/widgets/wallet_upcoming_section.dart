import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/theme_colors.dart';
import '../../../../core/utils/calculation_utils.dart';
import '../../../dashboard/providers/capital_provider.dart';
import '../../../subscriptions/providers/subscriptions_provider.dart';
import '../../providers/account_provider.dart';

/// Yaklaşan Ödemeler bölümü — önümüzdeki 14 gün içindeki ödenmemiş abonelikler.
class WalletUpcomingPaymentsSection extends ConsumerWidget {
  final SubscriptionsState subsState;

  const WalletUpcomingPaymentsSection({
    super.key,
    required this.subsState,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final upcoming = subsState.items
        .where((s) => s.isActive && !s.isPaidThisMonth && s.daysUntilPayment <= 14)
        .toList()
      ..sort((a, b) => a.daysUntilPayment.compareTo(b.daysUntilPayment));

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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Yaklaşan Ödemeler',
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
                fit: FlexFit.loose,
                child: Text(
                  'BU HAFTA',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                    color: context.textMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        if (upcoming.isEmpty)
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
                    Icons.event_available_outlined,
                    size: 22,
                    color: context.textMuted,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Yaklaşan ödeme bulunmuyor',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: context.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Önümüzdeki 14 gün içinde vadesi gelen bir faturanız veya aboneliğiniz yok.',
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
          Container(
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
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Column(
                children: upcoming.asMap().entries.map((entry) {
                  final i = entry.key;
                  final sub = entry.value;
                  final isLast = i == upcoming.length - 1;
                  return WalletUpcomingPaymentTile(
                    key: ValueKey(sub.id),
                    sub: sub,
                    isLast: isLast,
                    onPay: () async {
                      final success = await ref
                          .read(subscriptionsProvider.notifier)
                          .togglePaid(
                            sub.id,
                            accountsNotifier:
                                ref.read(accountsProvider.notifier),
                            capitalNotifier:
                                ref.read(capitalProvider.notifier),
                          );
                      if (context.mounted && success) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(
                            '${sub.name} ödendi ve bakiyeden düşüldü!',
                            style: TextStyle(
                              color: context.isDark
                                  ? const Color(0xFF0E1117)
                                  : Colors.white,
                            ),
                          ),
                          backgroundColor: context.accentGreen,
                        ));
                      }
                    },
                  );
                }).toList(),
              ),
            ),
          ),
      ],
    );
  }
}

/// Yaklaşan abonelik/fatura ödeme satırı.
class WalletUpcomingPaymentTile extends StatelessWidget {
  final SubscriptionItem sub;
  final bool isLast;
  final VoidCallback onPay;

  const WalletUpcomingPaymentTile({
    super.key,
    required this.sub,
    required this.isLast,
    required this.onPay,
  });

  String _dateLabel() {
    final now = DateTime.now();
    final days = sub.daysUntilPayment;
    final target = now.add(Duration(days: days));
    const months = [
      '', 'OCA', 'ŞUB', 'MAR', 'NİS', 'MAY', 'HAZ',
      'TEM', 'AĞU', 'EYL', 'EKİ', 'KAS', 'ARA',
    ];
    return '${target.day} ${months[target.month]}';
  }

  IconData _iconForSub() {
    final n = sub.name.toLowerCase();
    if (n.contains('elektrik') || n.contains('fatura')) {
      return Icons.bolt_outlined;
    }
    if (n.contains('internet') || n.contains('fiber')) {
      return Icons.wifi_outlined;
    }
    if (n.contains('kredi') || n.contains('kart')) {
      return Icons.credit_card_outlined;
    }
    return Icons.calendar_today_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final isUrgent = sub.daysUntilPayment <= 3;
    final chipBg = context.isDark
        ? context.surfaceMidColor
        : AppColors.surfaceContainerHigh;
    final dividerColor =
        context.isDark ? context.borderSubtle : AppColors.surfaceVariant;

    return Column(
      children: [
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onPay,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: context.surfaceMidColor,
                    ),
                    child: Icon(
                      _iconForSub(),
                      size: 18,
                      color: context.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                sub.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: context.textPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: chipBg,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                _dateLabel(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w600,
                                  color: context.textMuted,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          sub.category,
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
                      CalculationUtils.formatCurrency(sub.amount),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: context.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ExcludeSemantics(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: isUrgent ? context.primaryButtonBg : chipBg,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        isUrgent ? 'Öde' : 'Detay',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: isUrgent
                              ? context.primaryButtonFg
                              : context.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (!isLast)
          Divider(
            height: 1,
            indent: 62,
            color: dividerColor,
          ),
      ],
    );
  }
}
