import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/theme_colors.dart';
import '../../../../core/utils/calculation_utils.dart';
import '../../../../main.dart' show currentTabProvider;
import '../../../subscriptions/providers/subscriptions_provider.dart';
import '../../../transactions/providers/account_provider.dart';
import '../../providers/capital_provider.dart';

/// Yaklaşan ödenmemiş 1-2 fatura/aboneliği gösteren ve tek tıkla ödeme sağlayan önizleme kartı.
class UpcomingBillsPreview extends ConsumerWidget {
  const UpcomingBillsPreview({super.key});

  IconData _iconForSubscription(String name) {
    final n = name.toLowerCase();
    if (n.contains('netflix')) return Icons.movie_outlined;
    if (n.contains('spotify')) return Icons.graphic_eq;
    if (n.contains('youtube')) return Icons.play_circle_outline;
    if (n.contains('icloud') || n.contains('cloud')) return Icons.cloud_outlined;
    if (n.contains('spor') || n.contains('macfit') || n.contains('gym')) {
      return Icons.fitness_center_outlined;
    }
    if (n.contains('kira') || n.contains('konut')) return Icons.home_outlined;
    if (n.contains('telefon') || n.contains('internet')) {
      return Icons.wifi_outlined;
    }
    if (n.contains('fatura') || n.contains('elektrik') || n.contains('su')) {
      return Icons.bolt_outlined;
    }
    return Icons.subscriptions_outlined;
  }

  String _dueLabel(int days) {
    if (days <= 0) return 'Bugün ödeme günü';
    if (days == 1) return 'Yarın ödeme günü';
    return '$days gün kaldı';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subsState = ref.watch(subscriptionsProvider);
    final upcoming = subsState.items
        .where((s) => s.isActive && !s.isPaidThisMonth)
        .toList()
      ..sort((a, b) => a.daysUntilPayment.compareTo(b.daysUntilPayment));
    final previewItems = upcoming.take(2).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Yaklaşan Ödemeler',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: context.textPrimary,
                ),
              ),
            ),
            TextButton(
              onPressed: () {
                HapticFeedback.selectionClick();
                ref.read(currentTabProvider.notifier).state = 1;
              },
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Tümü',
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
          child: previewItems.isEmpty
              ? InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    ref.read(currentTabProvider.notifier).state = 1;
                  },
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 56),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      child: Row(
                        children: [
                          Icon(
                            Icons.event_available_outlined,
                            size: 20,
                            color: context.accentGreen,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Ödenmemiş yaklaşan fatura yok',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                color: context.textMuted,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Abonelikler',
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: context.textPrimary,
                            ),
                          ),
                          Icon(
                            Icons.chevron_right,
                            size: 16,
                            color: context.textPrimary,
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : Column(
                  children: previewItems.asMap().entries.map((entry) {
                    final index = entry.key;
                    final sub = entry.value;
                    final isLast = index == previewItems.length - 1;
                    final isUrgent = sub.daysUntilPayment <= 2;

                    return Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: isUrgent
                                      ? (context.isDark
                                          ? context.accentRed
                                              .withValues(alpha: 0.16)
                                          : AppColors.errorContainer)
                                      : context.surfaceMidColor,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  _iconForSubscription(sub.name),
                                  size: 19,
                                  color: isUrgent
                                      ? context.accentRed
                                      : context.textMuted,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      sub.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: context.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      _dueLabel(sub.daysUntilPayment),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: isUrgent
                                            ? FontWeight.w600
                                            : FontWeight.w400,
                                        color: isUrgent
                                            ? context.accentRed
                                            : context.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                CalculationUtils.formatCurrency(sub.amount),
                                maxLines: 1,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: context.textPrimary,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures()
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Semantics(
                                button: true,
                                label: '${sub.name} faturasını öde',
                                child: Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(10),
                                    onTap: () async {
                                      HapticFeedback.lightImpact();
                                      final messenger =
                                          ScaffoldMessenger.maybeOf(context);
                                      final paid = await ref
                                          .read(subscriptionsProvider.notifier)
                                          .togglePaid(
                                            sub.id,
                                            accountsNotifier: ref.read(
                                              accountsProvider.notifier,
                                            ),
                                            capitalNotifier: ref.read(
                                              capitalProvider.notifier,
                                            ),
                                          );
                                      if (!context.mounted) return;
                                      if (paid) {
                                        messenger?.showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              '${sub.name} ödendi olarak işaretlendi (${CalculationUtils.formatCurrency(sub.amount)})',
                                            ),
                                            backgroundColor: AppColors.secondary,
                                          ),
                                        );
                                      }
                                    },
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        minWidth: 48,
                                        minHeight: 48,
                                      ),
                                      child: Center(
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 7,
                                          ),
                                          decoration: BoxDecoration(
                                            color: context.primaryButtonBg,
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          child: Text(
                                            'Öde',
                                            maxLines: 1,
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: context.primaryButtonFg,
                                            ),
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
                        if (!isLast)
                          Divider(
                            height: 1,
                            indent: 64,
                            color: context.isDark
                                ? context.borderSubtle
                                : AppColors.surfaceVariant,
                          ),
                      ],
                    );
                  }).toList(),
                ),
        ),
      ],
    );
  }
}
