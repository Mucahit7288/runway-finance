import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/app_colors.dart';
import '../../debts/presentation/loan_detail_screen.dart';
import 'widgets/notifications_cards.dart';
import 'widgets/notifications_header_widgets.dart';
import 'widgets/notifications_models.dart';
import 'widgets/notifications_sheets.dart';

// ═══════════════════════════════════════════════════════════
//  BİLDİRİM MERKEZİ VE BÜTÇE UYARILARI EKRANI
// ═══════════════════════════════════════════════════════════
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  NotifFilter _filter = NotifFilter.all;

  // Bütçe kartı için dinamik değerler
  double _budgetLimit = 3500;
  final double _spentAmount = 3740;

  late List<NotifItem> _todayNotifs;
  late List<NotifItem> _olderNotifs;

  @override
  void initState() {
    super.initState();
    _todayNotifs = [
      const NotifItem(
        id: '1',
        type: NotifType.critical,
        title: 'Yemek & Sosyal Bütçesi Aşımı',
        timeLabel: '14 dakika önce • Kategori Harcaması',
        body:
            'Bu ay belirlenen ₺3.500 bütçesini ₺240 aştınız (%107 kullanım). Kalan 18 gün için harcama kısıtlaması önerilir.',
        isUnread: true,
        isUrgent: true,
      ),
      const NotifItem(
        id: '2',
        type: NotifType.reminder,
        title: 'Konut Kredisi Taksit Hatırlatması',
        timeLabel: '3 Gün Kaldı • Otomatik Ödeme',
        body:
            'Garanti BBVA 33. taksit tutarı (₺18.240,00) 3 gün sonra (15 Kasım) tahsil edilecek.',
        isUnread: true,
        isUrgent: false,
      ),
    ];

    _olderNotifs = [
      const NotifItem(
        id: '3',
        type: NotifType.reminder,
        title: 'Spotify Premium Yenileme Hatırlatması',
        timeLabel: 'Dün, 18:20 • Abonelik',
        body:
            'Yarın ₺89,99 tutarındaki aylık yenileme ücreti tahsil edilecek.',
        isUnread: true,
      ),
      const NotifItem(
        id: '4',
        type: NotifType.insight,
        title: 'Haftalık Finansal Özet Raporu',
        timeLabel: 'Pazartesi, 09:00 • Performans Analizi',
        body:
            'Geçen haftaya göre %14 daha az harcadınız ve toplam ₺1.420 tasarruf ettiniz! Harika bir disiplin sergilediniz.',
        isUnread: false,
      ),
      const NotifItem(
        id: '5',
        type: NotifType.security,
        title: 'Yeni Cihaz Girişi Doğrulandı',
        timeLabel: '2 gün önce • Güvenlik Denetimi',
        body:
            'iPhone 15 Pro cihazından çevrimdışı yedekleme senkronize edildi.',
        isUnread: false,
      ),
    ];
  }

  int get _unreadCount =>
      [..._todayNotifs, ..._olderNotifs].where((n) => n.isUnread).length;

  int get _criticalCount => [..._todayNotifs, ..._olderNotifs]
      .where((n) => n.type == NotifType.critical)
      .length;

  int get _reminderCount => [..._todayNotifs, ..._olderNotifs]
      .where(
        (n) => n.type == NotifType.reminder || n.type == NotifType.security,
      )
      .length;

  List<NotifItem> get _filteredToday =>
      _todayNotifs.where((n) => n.matchesFilter(_filter)).toList();

  List<NotifItem> get _filteredOlder =>
      _olderNotifs.where((n) => n.matchesFilter(_filter)).toList();

  // ── Tümünü Okundu Say ──────────────────────────────────────
  void _markAllAsRead() {
    HapticFeedback.lightImpact();
    setState(() {
      _todayNotifs =
          _todayNotifs.map((n) => n.copyWith(isUnread: false)).toList();
      _olderNotifs =
          _olderNotifs.map((n) => n.copyWith(isUnread: false)).toList();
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

  // ── Bildirim Silme ─────────────────────────────────────────
  void _removeNotif(String id) {
    HapticFeedback.lightImpact();
    setState(() {
      _todayNotifs.removeWhere((n) => n.id == id);
      _olderNotifs.removeWhere((n) => n.id == id);
    });
  }

  // ── Bütçeyi Güncelle Dialogu ───────────────────────────────
  void _showUpdateBudgetDialog() {
    showNotificationsUpdateBudgetDialog(
      context: context,
      currentLimit: _budgetLimit,
      onUpdated: (val) => setState(() => _budgetLimit = val),
    );
  }

  // ═══════════════════════════════════════════════════════════
  //  BUILD
  // ═══════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(context),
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
                unreadCount: _unreadCount,
                onMarkAll: _markAllAsRead,
              ),
              const SizedBox(height: 10),

              // Filtre Pilleri
              NotificationsFilterPills(
                current: _filter,
                totalCount: _todayNotifs.length + _olderNotifs.length,
                criticalCount: _criticalCount,
                reminderCount: _reminderCount,
                onChanged: (f) {
                  HapticFeedback.selectionClick();
                  setState(() => _filter = f);
                },
              ),
              const SizedBox(height: 20),

              // BUGÜN & KRİTİK UYARILAR
              if (_filteredToday.isNotEmpty) ...[
                NotificationsSectionHeader(
                  title: 'BUGÜN & KRİTİK UYARILAR',
                  subtitle: '12 Kasım Salı',
                  badge:
                      '${_filteredToday.where((n) => n.isUrgent).length} Acil',
                  showBadge: _filteredToday.any((n) => n.isUrgent),
                ),
                const SizedBox(height: 12),
                ..._filteredToday.map(
                  (n) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _buildNotifCard(n),
                  ),
                ),
                const SizedBox(height: 8),
              ],

              // DÜN & DAHA ESKİ
              if (_filteredOlder.isNotEmpty) ...[
                const NotificationsSectionHeader(
                  title: 'DÜN & DAHA ESKİ BİLDİRİMLER',
                  subtitle: 'Geçmiş Kayıtlar',
                  showBadge: false,
                ),
                const SizedBox(height: 12),
                ..._filteredOlder.map(
                  (n) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _buildNotifCard(n),
                  ),
                ),
                const SizedBox(height: 8),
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

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: AppColors.surfaceContainerLowest.withValues(alpha: 0.88),
      elevation: 0,
      scrolledUnderElevation: 1,
      shadowColor: AppColors.outlineVariant.withValues(alpha: 0.3),
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, size: 24, color: AppColors.onSurface),
        onPressed: () => Navigator.of(context).pop(),
        tooltip: 'Geri',
      ),
      title: const Text(
        'Bildirim Merkezi Ve Bütçe Uyarıları',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: AppColors.onSurface,
        ),
      ),
      centerTitle: false,
      titleSpacing: 0,
      actions: [
        IconButton(
          icon: const Icon(
            Icons.more_vert,
            size: 22,
            color: AppColors.onSurfaceVariant,
          ),
          onPressed: () => showNotificationsMoreMenu(
            context: context,
            onMarkAllRead: _markAllAsRead,
            onClearAll: () {
              setState(() {
                _todayNotifs.clear();
                _olderNotifs.clear();
              });
            },
            onOpenPreferences: () => showNotificationsPreferencesSheet(context),
          ),
          tooltip: 'Diğer İşlemler',
        ),
        Padding(
          padding: const EdgeInsets.only(right: 14),
          child: Container(
            width: 32,
            height: 32,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.onSurface,
            ),
            child: const Icon(Icons.person, size: 18, color: Colors.white),
          ),
        ),
      ],
    );
  }

  // ── Bildirim Kartı Yönlendirici ───────────────────────────
  Widget _buildNotifCard(NotifItem n) {
    switch (n.type) {
      case NotifType.critical:
        return NotificationsCriticalCard(
          item: n,
          budgetLimit: _budgetLimit,
          spentAmount: _spentAmount,
          onClose: () => _removeNotif(n.id),
          onUpdateBudget: _showUpdateBudgetDialog,
          onInspectExpenses: () => showNotificationsInspectExpensesSheet(context),
        );
      case NotifType.reminder:
        if (n.id == '2') {
          return NotificationsLoanReminderCard(
            item: n,
            onPayNow: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => LoanDetailScreen(
                    loan: LoanInfo(
                      bankName: 'Garanti BBVA',
                      loanType: 'Konut Kredisi',
                      icon: Icons.home_outlined,
                      originalAmount: 600000,
                      remainingAmount: 420500,
                      monthlyPayment: 18240,
                      monthlyInterestRate: 2.89,
                      totalInstallments: 60,
                      paidInstallments: 32,
                      dueDayOfMonth: 15,
                      startDate: DateTime(2022, 3, 15),
                    ),
                  ),
                ),
              );
            },
          );
        }
        return NotificationsSubscriptionCard(item: n);
      case NotifType.insight:
        return NotificationsInsightCard(item: n);
      case NotifType.security:
        return NotificationsSecurityCard(item: n);
    }
  }
}
