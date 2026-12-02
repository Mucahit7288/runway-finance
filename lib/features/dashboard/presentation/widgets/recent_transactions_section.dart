import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/theme_colors.dart';
import '../../../../core/utils/calculation_utils.dart';
import '../../../../main.dart'
    show currentTabProvider, walletInitialSubTabProvider;
import '../../../transactions/presentation/add_transaction_screen.dart';
import '../../../transactions/presentation/transaction_detail_screen.dart';
import '../../providers/capital_provider.dart';

/// Son 5 işlemi gösteren, gece dürtüsel etiketli ve taşma korumalı işlem listesi bölümü.
class RecentTransactionsSection extends ConsumerWidget {
  final CapitalState capitalState;

  const RecentTransactionsSection({
    super.key,
    required this.capitalState,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recent = capitalState.recentTransactions.take(5).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      'Son İşlemler',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: context.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Semantics(
                    button: true,
                    label: 'Yeni işlem ekle',
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(24),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const AddTransactionScreen(),
                              fullscreenDialog: true,
                            ),
                          );
                        },
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          child: Center(
                            child: Container(
                              width: 26,
                              height: 26,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: context.isDark
                                    ? context.surfaceMidColor
                                    : AppColors.surfaceContainerHigh,
                              ),
                              child: Icon(
                                Icons.add,
                                size: 16,
                                color: context.textPrimary,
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
            TextButton(
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: () {
                ref.read(walletInitialSubTabProvider.notifier).state = 1;
                ref.read(currentTabProvider.notifier).state = 0;
              },
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Tümünü Gör',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: context.textMuted,
                    ),
                  ),
                  Icon(
                    Icons.chevron_right,
                    size: 16,
                    color: context.textMuted,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: context.cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: context.isDark
                  ? context.borderSubtle
                  : AppColors.surfaceVariant,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: recent.isEmpty
              ? Padding(
                  padding:
                      const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
                  child: Center(
                    child: Column(
                      children: [
                        Icon(
                          Icons.receipt_long_outlined,
                          size: 32,
                          color: context.textMuted,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Henüz işlem yok. Hızlı aksiyonlardan gider veya gelir ekleyin.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: context.textMuted,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: recent.asMap().entries.map((entry) {
                    final i = entry.key;
                    final tx = entry.value;
                    final isLast = i == recent.length - 1;
                    return _TransactionTile(tx: tx, isLast: isLast);
                  }).toList(),
                ),
        ),
      ],
    );
  }
}

class _TransactionTile extends StatelessWidget {
  final TransactionEntry tx;
  final bool isLast;

  const _TransactionTile({
    required this.tx,
    required this.isLast,
  });

  IconData _iconForCategory(String category) {
    switch (category.toLowerCase()) {
      case 'yemek':
        return Icons.restaurant_outlined;
      case 'market':
      case 'alışveriş':
        return Icons.shopping_cart_outlined;
      case 'ulaşım':
        return Icons.directions_bus_outlined;
      case 'fatura':
        return Icons.bolt_outlined;
      case 'sağlık':
        return Icons.local_hospital_outlined;
      case 'eğlence':
        return Icons.celebration_outlined;
      case 'kahve':
        return Icons.coffee_outlined;
      case 'abonelik':
        return Icons.subscriptions_outlined;
      case 'sigara':
        return Icons.smoking_rooms_outlined;
      default:
        return Icons.receipt_outlined;
    }
  }

  String _formatTime(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final txDay = DateTime(dt.year, dt.month, dt.day);
    final diffDays = today.difference(txDay).inDays;
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');

    if (diffDays == 0) return 'Bugün, $hh:$mm';
    if (diffDays == 1) return 'Dün, $hh:$mm';
    return '${dt.day} ${_monthName(dt.month)}, $hh:$mm';
  }

  String _monthName(int m) {
    const months = [
      '',
      'Oca',
      'Şub',
      'Mar',
      'Nis',
      'May',
      'Haz',
      'Tem',
      'Ağu',
      'Eyl',
      'Eki',
      'Kas',
      'Ara',
    ];
    return months[m.clamp(1, 12)];
  }

  @override
  Widget build(BuildContext context) {
    final isImpulsive = tx.date.hour >= 0 && tx.date.hour < 5;

    return Column(
      children: [
        InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => TransactionDetailScreen(transaction: tx),
              ),
            );
          },
          borderRadius: isLast
              ? const BorderRadius.only(
                  bottomLeft: Radius.circular(16),
                  bottomRight: Radius.circular(16),
                )
              : BorderRadius.zero,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: context.surfaceMidColor,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    _iconForCategory(tx.category),
                    size: 20,
                    color: context.textMuted,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tx.note ?? tx.category,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: context.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Wrap(
                        spacing: 6,
                        runSpacing: 3,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            _formatTime(tx.date),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              color: context.textMuted,
                            ),
                          ),
                          if (isImpulsive)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: context.isDark
                                    ? context.accentRed.withValues(alpha: 0.16)
                                    : AppColors.errorContainer,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                '🌙 Dürtüsel',
                                maxLines: 1,
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w600,
                                  color: context.accentRed,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '-${CalculationUtils.formatCurrency(tx.amount)}',
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: context.textPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (!isLast)
          Divider(
            height: 1,
            indent: 66,
            color: context.isDark
                ? context.borderSubtle
                : AppColors.surfaceVariant,
          ),
      ],
    );
  }
}
