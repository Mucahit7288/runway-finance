import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/theme_colors.dart';
import '../../../core/utils/calculation_utils.dart';
import '../../../services/financial_intelligence_service.dart';
import '../../analytics/providers/category_budget_provider.dart';
import '../../subscriptions/providers/subscriptions_provider.dart';
import '../../transactions/providers/account_provider.dart';
import '../providers/capital_provider.dart';
import 'widgets/notifications_cards.dart';
import 'widgets/notifications_header_widgets.dart';
import 'widgets/notifications_models.dart';
import 'widgets/notifications_sheets.dart';

// ═══════════════════════════════════════════════════════════
//  BİLDİRİM MERKEZİ VE BÜTÇE UYARILARI EKRANI
// ═══════════════════════════════════════════════════════════
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotifEntry {
  final NotifItem item;
  final bool isTodayOrUrgent;
  final double? budgetLimit;
  final double? spentAmount;
  final String? categoryName;
  final bool isDailyLimit;
  final bool isMonthlyLimit;
  final SubscriptionItem? subscription;
  final List<String> tags;

  const _NotifEntry({
    required this.item,
    required this.isTodayOrUrgent,
    this.budgetLimit,
    this.spentAmount,
    this.categoryName,
    this.isDailyLimit = false,
    this.isMonthlyLimit = false,
    this.subscription,
    this.tags = const [],
  });
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  NotifFilter _filter = NotifFilter.all;
  final Set<String> _readIds = <String>{};
  final Set<String> _dismissedIds = <String>{};

  String _formatTurkishDate(DateTime date) {
    const months = [
      'Ocak',
      'Şubat',
      'Mart',
      'Nisan',
      'Mayıs',
      'Haziran',
      'Temmuz',
      'Ağustos',
      'Eylül',
      'Ekim',
      'Kasım',
      'Aralık',
    ];
    const weekdays = [
      'Pazartesi',
      'Salı',
      'Çarşamba',
      'Perşembe',
      'Cuma',
      'Cumartesi',
      'Pazar',
    ];
    return '${date.day} ${months[date.month - 1]} ${weekdays[date.weekday - 1]}';
  }

  String _formatShortDateTime(DateTime date) {
    const months = [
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
    final hh = date.hour.toString().padLeft(2, '0');
    final mm = date.minute.toString().padLeft(2, '0');
    return '${date.day} ${months[date.month - 1]}, $hh:$mm';
  }

  List<_NotifEntry> _buildEntries({
    required CapitalState capitalState,
    required SubscriptionsState subsState,
    required List<CategoryBudgetStatus> categoryBudgets,
    required FinancialIntelligenceReport fiReport,
  }) {
    final now = DateTime.now();
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final remainingDays = (daysInMonth - now.day).clamp(0, 31);
    final entries = <_NotifEntry>[];

    void addEntry(_NotifEntry raw) {
      if (_dismissedIds.contains(raw.item.id)) return;
      final item = raw.item.copyWith(
        isUnread: !_readIds.contains(raw.item.id),
      );
      entries.add(
        _NotifEntry(
          item: item,
          isTodayOrUrgent: raw.isTodayOrUrgent,
          budgetLimit: raw.budgetLimit,
          spentAmount: raw.spentAmount,
          categoryName: raw.categoryName,
          isDailyLimit: raw.isDailyLimit,
          isMonthlyLimit: raw.isMonthlyLimit,
          subscription: raw.subscription,
          tags: raw.tags,
        ),
      );
    }

    // 1. Kategori bütçeleri (aşım veya >= %75 uyarı)
    for (final status in categoryBudgets) {
      if (status.level != CategoryBudgetLevel.exceeded &&
          status.level != CategoryBudgetLevel.warning) {
        continue;
      }
      final isExceeded = status.level == CategoryBudgetLevel.exceeded;
      final pct = (status.ratio * 100).toStringAsFixed(0);
      final body = isExceeded
          ? 'Bu ay ${status.category} için belirlenen ${CalculationUtils.formatCurrency(status.limit)} bütçeyi ${CalculationUtils.formatCurrency(status.spent - status.limit)} aştınız (%$pct kullanım).${remainingDays > 0 ? ' Ay sonuna kalan $remainingDays gün için harcama kontrolü önerilir.' : ''}'
          : '${status.category} bütçesinin %$pct\'ini kullandınız (${CalculationUtils.formatCurrency(status.spent)} / ${CalculationUtils.formatCurrency(status.limit)}). Kalan limit: ${CalculationUtils.formatCurrency(status.remaining)}.';

      addEntry(
        _NotifEntry(
          item: NotifItem(
            id: 'cat_budget_${status.category}',
            type: NotifType.critical,
            title: isExceeded
                ? '${status.category} Bütçesi Aşıldı'
                : '${status.category} Bütçe Sınırına Yaklaştı',
            timeLabel: 'Bu Ay • Kategori Bütçesi',
            body: body,
            isUrgent: isExceeded,
          ),
          isTodayOrUrgent: true,
          budgetLimit: status.limit,
          spentAmount: status.spent,
          categoryName: status.category,
        ),
      );
    }

    // 2. Günlük & aylık harcama limit uyarıları (>= %80)
    if (capitalState.dailySpendingLimit > 0 &&
        capitalState.todaySpent >= capitalState.dailySpendingLimit * 0.8) {
      final isOver = capitalState.todaySpent >= capitalState.dailySpendingLimit;
      final pct =
          ((capitalState.todaySpent / capitalState.dailySpendingLimit) * 100)
              .toStringAsFixed(0);
      addEntry(
        _NotifEntry(
          item: NotifItem(
            id: 'limit_daily',
            type: NotifType.critical,
            title: isOver
                ? 'Günlük Harcama Limiti Aşıldı'
                : 'Günlük Harcama Limitine Yaklaşıldı',
            timeLabel: 'Bugün • Günlük Limit',
            body: isOver
                ? 'Bugün toplam ${CalculationUtils.formatCurrency(capitalState.todaySpent)} harcayarak ${CalculationUtils.formatCurrency(capitalState.dailySpendingLimit)} günlük limitinizi ${CalculationUtils.formatCurrency(capitalState.todaySpent - capitalState.dailySpendingLimit)} aştınız.'
                : 'Bugün ${CalculationUtils.formatCurrency(capitalState.todaySpent)} harcadınız; ${CalculationUtils.formatCurrency(capitalState.dailySpendingLimit)} günlük limitinizin %$pct\'ine ulaştınız.',
            isUrgent: isOver,
          ),
          isTodayOrUrgent: true,
          budgetLimit: capitalState.dailySpendingLimit,
          spentAmount: capitalState.todaySpent,
          isDailyLimit: true,
        ),
      );
    }

    final monthSpent = capitalState.currentMonthTotalExpense;
    if (capitalState.monthlySpendingLimit > 0 &&
        monthSpent >= capitalState.monthlySpendingLimit * 0.8) {
      final isOver = monthSpent >= capitalState.monthlySpendingLimit;
      final pct = ((monthSpent / capitalState.monthlySpendingLimit) * 100)
          .toStringAsFixed(0);
      addEntry(
        _NotifEntry(
          item: NotifItem(
            id: 'limit_monthly',
            type: NotifType.critical,
            title: isOver
                ? 'Aylık Harcama Limiti Aşıldı'
                : 'Aylık Harcama Limitine Yaklaşıldı',
            timeLabel: 'Bu Ay • Aylık Limit',
            body: isOver
                ? 'Bu ay toplam ${CalculationUtils.formatCurrency(monthSpent)} harcayarak ${CalculationUtils.formatCurrency(capitalState.monthlySpendingLimit)} aylık limitinizi ${CalculationUtils.formatCurrency(monthSpent - capitalState.monthlySpendingLimit)} aştınız.'
                : 'Bu ay ${CalculationUtils.formatCurrency(monthSpent)} harcadınız; ${CalculationUtils.formatCurrency(capitalState.monthlySpendingLimit)} aylık limitinizin %$pct\'ine ulaştınız.',
            isUrgent: isOver,
          ),
          isTodayOrUrgent: true,
          budgetLimit: capitalState.monthlySpendingLimit,
          spentAmount: monthSpent,
          isMonthlyLimit: true,
        ),
      );
    }

    // 3. 7 gün içinde yaklaşan ödenmemiş aktif abonelikler
    final upcomingSubs = subsState.items
        .where(
          (sub) =>
              !sub.isPaidThisMonth &&
              sub.isActive &&
              sub.daysUntilPayment <= 7,
        )
        .toList()
      ..sort((a, b) => a.daysUntilPayment.compareTo(b.daysUntilPayment));

    for (final sub in upcomingSubs) {
      final days = sub.daysUntilPayment;
      final amountStr = CalculationUtils.formatCurrency(sub.amount);
      final timeLabel = days == 0
          ? 'Bugün Ödeme Günü • Abonelik'
          : days == 1
              ? 'Yarın • Abonelik'
              : '$days Gün Kaldı • Abonelik';
      final body = days == 0
          ? 'Bugün $amountStr tutarındaki ${sub.name} ödemeniz bulunuyor.'
          : days == 1
              ? 'Yarın $amountStr tutarındaki ${sub.name} yenileme ücreti tahsil edilecek.'
              : '$days gün sonra (ayın ${sub.paymentDay}. günü) $amountStr tutarındaki ${sub.name} ödemesi yaklaşmaktadır.';

      addEntry(
        _NotifEntry(
          item: NotifItem(
            id: 'sub_due_${sub.id}',
            type: NotifType.reminder,
            title: '${sub.name} Ödeme Hatırlatması',
            timeLabel: timeLabel,
            body: body,
            isUrgent: days <= 1,
          ),
          isTodayOrUrgent: days <= 1,
          subscription: sub,
        ),
      );
    }

    // 4. Finansal zeka uyarıları: fiyat artışları, harcama anomalileri, nakit açığı ve düzenli gider adayları
    for (final hike in fiReport.anomalies.priceHikes) {
      addEntry(
        _NotifEntry(
          item: NotifItem(
            id: 'fi_hike_${hike.subscription.id}',
            type: NotifType.critical,
            title: '${hike.subscription.name} Fiyat Artışı',
            timeLabel:
                'Abonelik Analizi • +%${hike.increasePercent.toStringAsFixed(0)} Artış',
            body:
                '${hike.subscription.name} tutarı ${CalculationUtils.formatCurrency(hike.previousAmount)} seviyesinden ${CalculationUtils.formatCurrency(hike.currentAmount)} seviyesine yükseldi (+${CalculationUtils.formatCurrency(hike.increaseAmount)}).',
            isUrgent: hike.increasePercent >= 20,
          ),
          isTodayOrUrgent: true,
        ),
      );
    }

    for (final anomaly in fiReport.anomalies.transactionAnomalies.take(3)) {
      final tx = anomaly.transaction;
      final label = (tx.note != null && tx.note!.trim().isNotEmpty)
          ? '${tx.note!.trim()} (${CalculationUtils.formatCurrency(tx.amount)})'
          : '${CalculationUtils.formatCurrency(tx.amount)} tutarındaki işlem';
      addEntry(
        _NotifEntry(
          item: NotifItem(
            id: 'fi_anomaly_${tx.id}',
            type: NotifType.critical,
            title: 'Olağandışı ${tx.category} Harcaması',
            timeLabel:
                'Anomali Tespiti • ${anomaly.multiplier.toStringAsFixed(1)}x Ortalama',
            body:
                '$label, ${tx.category} ortalamasının (${CalculationUtils.formatCurrency(anomaly.categoryAverage)}) ${anomaly.multiplier.toStringAsFixed(1)} katı seviyesinde.',
            isUrgent: anomaly.multiplier >= 2.5,
          ),
          isTodayOrUrgent: true,
        ),
      );
    }

    if (fiReport.forecast.status == ForecastStatus.deficit &&
        capitalState.recentTransactions.isNotEmpty) {
      addEntry(
        _NotifEntry(
          item: NotifItem(
            id: 'fi_forecast_deficit',
            type: NotifType.critical,
            title: 'Ay Sonu Nakit Açığı Riski',
            timeLabel: 'Nakit Akışı Tahmini',
            body:
                'Mevcut harcama hızıyla ay sonu tahmini bakiyeniz ${CalculationUtils.formatCurrency(fiReport.forecast.projectedEndOfMonthBalance)} görünüyor.',
            isUrgent: true,
          ),
          isTodayOrUrgent: true,
        ),
      );
    }

    for (final candidate in fiReport.recurringCandidates
        .where((c) => c.confidence >= 0.7)
        .take(2)) {
      addEntry(
        _NotifEntry(
          item: NotifItem(
            id:
                'fi_recurring_${candidate.displayName}_${candidate.suggestedPaymentDay}',
            type: NotifType.insight,
            title: 'Düzenli Gider Adayı: ${candidate.displayName}',
            timeLabel:
                'Tekrarlayan İşlem • ~${candidate.averageIntervalDays.round()} Günde Bir',
            body:
                'Yaklaşık ${CalculationUtils.formatCurrency(candidate.averageAmount)} tutarında ${candidate.occurrenceCount} kez tekrarlayan gider tespit edildi. Aboneliklere ekleyerek takip edebilirsiniz.',
            isUrgent: false,
          ),
          isTodayOrUrgent: false,
          tags: [
            'Güven %${(candidate.confidence * 100).round()}',
            '${candidate.occurrenceCount} Tekrar',
          ],
        ),
      );
    }

    return entries;
  }

  // ── Tümünü Okundu Say ──────────────────────────────────────
  void _markAllAsRead(List<_NotifEntry> entries) {
    HapticFeedback.lightImpact();
    setState(() {
      for (final e in entries) {
        _readIds.add(e.item.id);
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        backgroundColor: AppColors.secondary,
        behavior: SnackBarBehavior.floating,
        content: Row(
          children: [
            Icon(Icons.done_all, color: Colors.white, size: 20),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Tüm bildirimler okundu sayıldı.',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Bildirim Silme / Temizleme ─────────────────────────────
  void _removeNotif(String id) {
    HapticFeedback.lightImpact();
    setState(() {
      _dismissedIds.add(id);
    });
  }

  void _clearAll(List<_NotifEntry> entries) {
    HapticFeedback.lightImpact();
    setState(() {
      for (final e in entries) {
        _dismissedIds.add(e.item.id);
      }
    });
  }

  // ── Gerçek Provider Üzerinden Limit / Bütçe Güncelleme ─────
  void _showRealBudgetUpdateDialog(_NotifEntry entry) {
    final currentLimit = entry.budgetLimit ?? 0;
    final ctrl = TextEditingController(
      text: currentLimit > 0 ? currentLimit.toStringAsFixed(0) : '',
    );
    final title = entry.categoryName != null
        ? '${entry.categoryName} Bütçesi'
        : entry.isDailyLimit
            ? 'Günlük Harcama Limiti'
            : 'Aylık Harcama Limiti';

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: dialogContext.cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          title,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: dialogContext.textPrimary,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Yeni harcama tavanını belirleyerek uyarı eşiğini güncelleyin.',
              style: TextStyle(fontSize: 13, color: dialogContext.textMuted),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: ctrl,
              keyboardType: TextInputType.number,
              autofocus: true,
              style: TextStyle(color: dialogContext.textPrimary),
              decoration: InputDecoration(
                prefixText: '₺ ',
                filled: true,
                fillColor: dialogContext.surfaceLowColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(
              'Vazgeç',
              style: TextStyle(color: dialogContext.textMuted),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: dialogContext.primaryButtonBg,
              foregroundColor: dialogContext.primaryButtonFg,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () async {
              final val = double.tryParse(
                ctrl.text.trim().replaceAll('.', '').replaceAll(',', '.'),
              );
              if (val == null || val <= 0) return;

              if (entry.categoryName != null) {
                await ref
                    .read(categoryBudgetsProvider.notifier)
                    .setLimit(entry.categoryName!, val);
              } else if (entry.isDailyLimit) {
                await ref
                    .read(capitalProvider.notifier)
                    .setSpendingLimits(daily: val);
              } else if (entry.isMonthlyLimit) {
                await ref
                    .read(capitalProvider.notifier)
                    .setSpendingLimits(monthly: val);
              }

              if (!dialogContext.mounted) return;
              Navigator.pop(dialogContext);
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    '$title ${CalculationUtils.formatCurrency(val)} olarak güncellendi.',
                  ),
                ),
              );
            },
            child: const Text('Güncelle'),
          ),
        ],
      ),
    );
  }

  // ── Gerçek İşlemleri İnceleme Sheet'i ──────────────────────
  void _showRealExpensesSheet(
    _NotifEntry entry,
    List<TransactionEntry> allTransactions,
  ) {
    final now = DateTime.now();
    final matching = allTransactions.where((tx) {
      if (entry.categoryName != null) {
        return tx.date.year == now.year &&
            tx.date.month == now.month &&
            tx.category.toLowerCase() == entry.categoryName!.toLowerCase();
      }
      if (entry.isDailyLimit) {
        return tx.date.year == now.year &&
            tx.date.month == now.month &&
            tx.date.day == now.day;
      }
      return tx.date.year == now.year && tx.date.month == now.month;
    }).toList();

    final sheetTitle = entry.categoryName != null
        ? '${entry.categoryName} Harcamaları'
        : entry.isDailyLimit
            ? 'Bugünkü Harcamalar'
            : 'Bu Ayki Harcamalar';
    final total = matching.fold<double>(0.0, (sum, tx) => sum + tx.amount);

    showModalBottomSheet(
      context: context,
      backgroundColor: context.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: sheetCtx.borderSubtle,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    sheetTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: sheetCtx.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  flex: 0,
                  child: Text(
                    'Toplam ${CalculationUtils.formatCurrency(total)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: sheetCtx.accentRed,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (matching.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  'Bu dönem için kayıtlı harcama bulunamadı.',
                  style: TextStyle(color: sheetCtx.textMuted),
                ),
              )
            else
              ...matching.take(5).map(
                    (tx) => NotificationsExpensePreviewRow(
                      merchant: (tx.note != null && tx.note!.trim().isNotEmpty)
                          ? tx.note!.trim()
                          : tx.category,
                      date: _formatShortDateTime(tx.date),
                      amount: CalculationUtils.formatCurrency(tx.amount),
                    ),
                  ),
          ],
        ),
      ),
    );
  }

  Future<void> _markSubscriptionPaid(SubscriptionItem sub) async {
    final paid = await ref.read(subscriptionsProvider.notifier).togglePaid(
          sub.id,
          accountsNotifier: ref.read(accountsProvider.notifier),
          capitalNotifier: ref.read(capitalProvider.notifier),
        );
    if (!mounted) return;
    if (paid) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${sub.name} ödendi olarak işaretlendi (${CalculationUtils.formatCurrency(sub.amount)})',
          ),
        ),
      );
    }
  }

  // ═══════════════════════════════════════════════════════════
  //  BUILD
  // ═══════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final capitalState = ref.watch(capitalProvider);
    final subsState = ref.watch(subscriptionsProvider);
    final categoryBudgets = ref.watch(categoryBudgetStatusesProvider);
    final fiReport = ref.watch(financialIntelligenceProvider);

    final allEntries = _buildEntries(
      capitalState: capitalState,
      subsState: subsState,
      categoryBudgets: categoryBudgets,
      fiReport: fiReport,
    );

    final unreadCount = allEntries.where((e) => e.item.isUnread).length;
    final criticalCount =
        allEntries.where((e) => e.item.type == NotifType.critical).length;
    final reminderCount = allEntries
        .where(
          (e) =>
              e.item.type == NotifType.reminder ||
              e.item.type == NotifType.security,
        )
        .length;

    final filteredToday = allEntries
        .where((e) => e.isTodayOrUrgent && e.item.matchesFilter(_filter))
        .toList();
    final filteredOlder = allEntries
        .where((e) => !e.isTodayOrUrgent && e.item.matchesFilter(_filter))
        .toList();

    final isFilteredEmpty = filteredToday.isEmpty && filteredOlder.isEmpty;

    return Scaffold(
      backgroundColor: context.bgColor,
      appBar: _buildAppBar(context, allEntries),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 16),

              // Okunmamış bar + Filtreler
              NotificationsTopBar(
                unreadCount: unreadCount,
                onMarkAll: () => _markAllAsRead(allEntries),
              ),
              const SizedBox(height: 10),

              // Filtre Pilleri
              NotificationsFilterPills(
                current: _filter,
                totalCount: allEntries.length,
                criticalCount: criticalCount,
                reminderCount: reminderCount,
                onChanged: (f) {
                  HapticFeedback.selectionClick();
                  setState(() => _filter = f);
                },
              ),
              const SizedBox(height: 20),

              if (isFilteredEmpty) ...[
                const Center(child: NotificationsEmptyState()),
                const SizedBox(height: 16),
              ] else ...[
                // BUGÜN & KRİTİK UYARILAR
                if (filteredToday.isNotEmpty) ...[
                  NotificationsSectionHeader(
                    title: 'BUGÜN & KRİTİK UYARILAR',
                    subtitle: _formatTurkishDate(DateTime.now()),
                    badge:
                        '${filteredToday.where((e) => e.item.isUrgent).length} Acil',
                    showBadge: filteredToday.any((e) => e.item.isUrgent),
                  ),
                  const SizedBox(height: 12),
                  ...filteredToday.map(
                    (entry) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _buildNotifCard(
                        entry,
                        capitalState.recentTransactions,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],

                // YAKLAŞAN ÖDEMELER & ANALİZLER
                if (filteredOlder.isNotEmpty) ...[
                  const NotificationsSectionHeader(
                    title: 'YAKLAŞAN ÖDEMELER & ANALİZLER',
                    subtitle: 'Güncel Durum',
                    showBadge: false,
                  ),
                  const SizedBox(height: 12),
                  ...filteredOlder.map(
                    (entry) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _buildNotifCard(
                        entry,
                        capitalState.recentTransactions,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ],

              // Bildirim Tercihleri Girişi
              NotificationsPreferencesEntryCard(
                onTap: () => showNotificationsPreferencesSheet(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(
    BuildContext context,
    List<_NotifEntry> allEntries,
  ) {
    return AppBar(
      backgroundColor: context.cardColor.withValues(alpha: 0.88),
      elevation: 0,
      scrolledUnderElevation: 1,
      shadowColor: context.borderSubtle.withValues(alpha: 0.3),
      leading: IconButton(
        icon: Icon(Icons.arrow_back, size: 24, color: context.textPrimary),
        onPressed: () => Navigator.of(context).pop(),
        tooltip: 'Geri',
      ),
      title: Text(
        'Bildirim Merkezi Ve Bütçe Uyarıları',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: context.textPrimary,
        ),
      ),
      centerTitle: false,
      titleSpacing: 0,
      actions: [
        IconButton(
          icon: Icon(
            Icons.more_vert,
            size: 22,
            color: context.textMuted,
          ),
          onPressed: () => showNotificationsMoreMenu(
            context: context,
            onMarkAllRead: () => _markAllAsRead(allEntries),
            onClearAll: () => _clearAll(allEntries),
            onOpenPreferences: () => showNotificationsPreferencesSheet(context),
          ),
          tooltip: 'Diğer İşlemler',
        ),
      ],
    );
  }

  // ── Bildirim Kartı Yönlendirici ───────────────────────────
  Widget _buildNotifCard(
    _NotifEntry entry,
    List<TransactionEntry> recentTransactions,
  ) {
    final n = entry.item;
    switch (n.type) {
      case NotifType.critical:
        final hasBudgetControls = entry.categoryName != null ||
            entry.isDailyLimit ||
            entry.isMonthlyLimit;
        return NotificationsCriticalCard(
          item: n,
          budgetLimit: entry.budgetLimit,
          spentAmount: entry.spentAmount,
          onClose: () => _removeNotif(n.id),
          onUpdateBudget:
              hasBudgetControls ? () => _showRealBudgetUpdateDialog(entry) : null,
          onInspectExpenses: hasBudgetControls
              ? () => _showRealExpensesSheet(entry, recentTransactions)
              : null,
          updateBudgetLabel:
              entry.categoryName != null ? 'Bütçeyi Güncelle' : 'Limiti Güncelle',
        );
      case NotifType.reminder:
        final sub = entry.subscription;
        return NotificationsSubscriptionCard(
          item: n,
          accountLabel: sub?.accountName,
          emoji: sub?.emoji,
          onClose: () => _removeNotif(n.id),
          onPayNow: sub != null ? () => _markSubscriptionPaid(sub) : null,
        );
      case NotifType.insight:
        return NotificationsInsightCard(
          item: n,
          tags: entry.tags,
          onClose: () => _removeNotif(n.id),
        );
      case NotifType.security:
        return NotificationsSecurityCard(item: n);
    }
  }
}
