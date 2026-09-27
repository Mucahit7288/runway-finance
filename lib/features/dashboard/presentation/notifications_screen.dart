import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/app_colors.dart';

// ═══════════════════════════════════════════════════════════
//  Bildirim Modeli
// ═══════════════════════════════════════════════════════════
enum _NotifType { critical, reminder, insight, security }

enum _NotifFilter { all, critical, reminder }

class _NotifItem {
  final String id;
  final _NotifType type;
  final String title;
  final String timeLabel;
  final String body;
  final bool isUnread;
  final bool isUrgent;

  const _NotifItem({
    required this.id,
    required this.type,
    required this.title,
    required this.timeLabel,
    required this.body,
    this.isUnread = false,
    this.isUrgent = false,
  });

  bool matchesFilter(_NotifFilter f) {
    if (f == _NotifFilter.all) return true;
    if (f == _NotifFilter.critical) {
      return type == _NotifType.critical;
    }
    if (f == _NotifFilter.reminder) {
      return type == _NotifType.reminder || type == _NotifType.security;
    }
    return true;
  }
}

// ═══════════════════════════════════════════════════════════
//  BİLDİRİM MERKEZİ EKRANI
// ═══════════════════════════════════════════════════════════
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  _NotifFilter _filter = _NotifFilter.all;

  final List<_NotifItem> _todayNotifs = const [
    _NotifItem(
      id: '1',
      type: _NotifType.critical,
      title: 'Yemek & Sosyal Bütçesi Aşımı',
      timeLabel: '14 dakika önce • Kategori Harcaması',
      body:
          'Bu ay belirlenen ₺3.500 bütçesini ₺240 aştınız (%107 kullanım). Kalan 18 gün için harcama kısıtlaması önerilir.',
      isUnread: true,
      isUrgent: true,
    ),
    _NotifItem(
      id: '2',
      type: _NotifType.reminder,
      title: 'Konut Kredisi Taksit Hatırlatması',
      timeLabel: '3 Gün Kaldı • Otomatik Ödeme',
      body:
          'Garanti BBVA 33. taksit tutarı (₺18.240,00) 3 gün sonra (15 Kasım) tahsil edilecek.',
      isUnread: true,
      isUrgent: false,
    ),
  ];

  final List<_NotifItem> _olderNotifs = const [
    _NotifItem(
      id: '3',
      type: _NotifType.reminder,
      title: 'Spotify Premium Yenileme Hatırlatması',
      timeLabel: 'Dün, 18:20 • Abonelik',
      body:
          'Yarın ₺89,99 tutarındaki aylık yenileme ücreti tahsil edilecek.',
      isUnread: true,
    ),
    _NotifItem(
      id: '4',
      type: _NotifType.insight,
      title: 'Haftalık Finansal Özet Raporu',
      timeLabel: 'Pazartesi, 09:00 • Performans Analizi',
      body:
          'Geçen haftaya göre %14 daha az harcadınız ve toplam ₺1.420 tasarruf ettiniz! Harika bir disiplin sergilediniz.',
      isUnread: false,
    ),
    _NotifItem(
      id: '5',
      type: _NotifType.security,
      title: 'Yeni Cihaz Girişi Doğrulandı',
      timeLabel: '2 gün önce • Güvenlik Denetimi',
      body:
          'iPhone 15 Pro cihazından çevrimdışı yedekleme senkronize edildi.',
      isUnread: false,
    ),
  ];

  int get _unreadCount =>
      [..._todayNotifs, ..._olderNotifs].where((n) => n.isUnread).length;

  int get _criticalCount =>
      [..._todayNotifs, ..._olderNotifs]
          .where((n) => n.type == _NotifType.critical)
          .length;

  int get _reminderCount =>
      [..._todayNotifs, ..._olderNotifs]
          .where((n) => n.type == _NotifType.reminder || n.type == _NotifType.security)
          .length;

  List<_NotifItem> get _filteredToday =>
      _todayNotifs.where((n) => n.matchesFilter(_filter)).toList();

  List<_NotifItem> get _filteredOlder =>
      _olderNotifs.where((n) => n.matchesFilter(_filter)).toList();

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
              _TopBar(
                unreadCount: _unreadCount,
                onMarkAll: () => HapticFeedback.lightImpact(),
              ),
              const SizedBox(height: 10),

              // Filtre Pilleri
              _FilterPills(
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
                _SectionHeader(
                  title: 'BUGÜN & KRİTİK UYARILAR',
                  subtitle: '12 Kasım Salı',
                  badge: '${_filteredToday.where((n) => n.isUrgent).length} Acil',
                  showBadge: _filteredToday.any((n) => n.isUrgent),
                ),
                const SizedBox(height: 12),
                ..._filteredToday.map((n) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _buildNotifCard(n),
                    )),
                const SizedBox(height: 8),
              ],

              // DÜN & DAHA ESKİ
              if (_filteredOlder.isNotEmpty) ...[
                _SectionHeader(
                  title: 'DÜN & DAHA ESKİ BİLDİRİMLER',
                  subtitle: 'Geçmiş Kayıtlar',
                  showBadge: false,
                ),
                const SizedBox(height: 12),
                ..._filteredOlder.map((n) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _buildNotifCard(n),
                    )),
                const SizedBox(height: 8),
              ],

              // Bildirim Tercihleri Girişi
              _PreferencesEntryCard(),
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
        'Bildirim Merkezi',
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: AppColors.onSurface,
        ),
      ),
      centerTitle: false,
      titleSpacing: 4,
      actions: [
        IconButton(
          icon: const Icon(Icons.more_vert, size: 22, color: AppColors.onSurfaceVariant),
          onPressed: () => _showMoreMenu(context),
          tooltip: 'Diğer İşlemler',
        ),
        Padding(
          padding: const EdgeInsets.only(right: 12),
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
  Widget _buildNotifCard(_NotifItem n) {
    switch (n.type) {
      case _NotifType.critical:
        return _CriticalNotifCard(item: n);
      case _NotifType.reminder:
        if (n.id == '2') return _LoanReminderCard(item: n);
        return _SubscriptionReminderCard(item: n);
      case _NotifType.insight:
        return _InsightNotifCard(item: n);
      case _NotifType.security:
        return _SecurityNotifCard(item: n);
    }
  }

  void _showMoreMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: AppColors.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            _MoreMenuRow(
              icon: Icons.done_all,
              label: 'Tümünü Okundu Say',
              onTap: () => Navigator.pop(context),
            ),
            _MoreMenuRow(
              icon: Icons.delete_sweep_outlined,
              label: 'Tüm Bildirimleri Temizle',
              onTap: () => Navigator.pop(context),
            ),
            _MoreMenuRow(
              icon: Icons.tune,
              label: 'Bildirim Tercihleri',
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Üst Okunmamış Bar ─────────────────────────────────────────────────────────

class _TopBar extends StatelessWidget {
  final int unreadCount;
  final VoidCallback onMarkAll;

  const _TopBar({required this.unreadCount, required this.onMarkAll});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Pulsing red dot + okunmamış sayısı
        Row(
          children: [
            SizedBox(
              width: 12,
              height: 12,
              child: Stack(
                children: [
                  const Positioned.fill(
                    child: _PulsingDot(),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '$unreadCount okunmamış bildirim',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.onSurface,
              ),
            ),
          ],
        ),
        const Spacer(),

        // Tümünü Okundu Say butonu
        GestureDetector(
          onTap: onMarkAll,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainer,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Icon(
                  Icons.done_all,
                  size: 15,
                  color: AppColors.onSurfaceVariant,
                ),
                SizedBox(width: 5),
                Text(
                  'Tümünü Okundu Say',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.3,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ── Animasyonlu kırmızı nokta ─────────────────────────────────────────────────

class _PulsingDot extends StatefulWidget {
  const _PulsingDot();

  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _scale = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _scale,
      builder: (_, __) => Transform.scale(
        scale: _scale.value,
        child: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.error.withValues(alpha: 0.4),
          ),
          child: Center(
            child: Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.error,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Filtre Pilleri ────────────────────────────────────────────────────────────

class _FilterPills extends StatelessWidget {
  final _NotifFilter current;
  final int totalCount;
  final int criticalCount;
  final int reminderCount;
  final ValueChanged<_NotifFilter> onChanged;

  const _FilterPills({
    required this.current,
    required this.totalCount,
    required this.criticalCount,
    required this.reminderCount,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _FilterPill(
            label: 'Tümü',
            count: '$totalCount',
            isSelected: current == _NotifFilter.all,
            countBg: AppColors.surfaceContainerLowest.withValues(alpha: 0.25),
            countColor: Colors.white,
            onTap: () => onChanged(_NotifFilter.all),
          ),
          const SizedBox(width: 8),
          _FilterPill(
            label: 'Kritik & Uyarılar',
            count: '$criticalCount',
            isSelected: current == _NotifFilter.critical,
            countBg: AppColors.errorContainer,
            countColor: AppColors.error,
            onTap: () => onChanged(_NotifFilter.critical),
          ),
          const SizedBox(width: 8),
          _FilterPill(
            label: 'Hatırlatıcılar',
            count: '$reminderCount',
            isSelected: current == _NotifFilter.reminder,
            countBg: AppColors.surfaceContainerHighest,
            countColor: AppColors.onSurfaceVariant,
            onTap: () => onChanged(_NotifFilter.reminder),
          ),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final String count;
  final bool isSelected;
  final Color countBg;
  final Color countColor;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.count,
    required this.isSelected,
    required this.countBg,
    required this.countColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.onSurface : AppColors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(20),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  )
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: isSelected ? Colors.white : AppColors.onSurface,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: isSelected
                    ? Colors.white.withValues(alpha: 0.2)
                    : countBg,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                count,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: isSelected ? Colors.white : countColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Bölüm Başlığı ─────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final String badge;
  final bool showBadge;

  const _SectionHeader({
    required this.title,
    required this.subtitle,
    this.badge = '',
    required this.showBadge,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Row(
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.7,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.outlineVariant,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        if (showBadge)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.errorContainer,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              badge,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.error,
              ),
            ),
          ),
      ],
    );
  }
}

// ── 1. Kritik Bütçe Aşımı Kartı ──────────────────────────────────────────────

class _CriticalNotifCard extends StatefulWidget {
  final _NotifItem item;
  const _CriticalNotifCard({required this.item});

  @override
  State<_CriticalNotifCard> createState() => _CriticalNotifCardState();
}

class _CriticalNotifCardState extends State<_CriticalNotifCard> {
  bool _dismissed = false;

  @override
  Widget build(BuildContext context) {
    if (_dismissed) return const SizedBox.shrink();

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Sol kırmızı şerit
            Container(width: 5, color: AppColors.error),

            // İçerik
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Başlık satırı
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppColors.errorContainer.withValues(alpha: 0.6),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.warning_amber_rounded,
                              size: 22, color: AppColors.error),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      widget.item.title,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.onSurface,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: const BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: AppColors.error,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                widget.item.timeLabel,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Kapat
                        GestureDetector(
                          onTap: () => setState(() => _dismissed = true),
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.transparent,
                            ),
                            child: const Icon(Icons.close,
                                size: 18, color: AppColors.onSurfaceVariant),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Açıklama
                    RichText(
                      text: const TextSpan(
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.onSurfaceVariant,
                          height: 1.5,
                        ),
                        children: [
                          TextSpan(text: 'Bu ay belirlenen '),
                          TextSpan(
                            text: '₺3.500',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.onSurface,
                            ),
                          ),
                          TextSpan(text: ' bütçesini '),
                          TextSpan(
                            text: '₺240',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.error,
                            ),
                          ),
                          TextSpan(
                              text:
                                  ' aştınız (%107 kullanım). Kalan 18 gün için harcama kısıtlaması önerilir.'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // İlerleme çubuğu
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: const [
                            Text(
                              'Kullanılan: ₺3.740,00',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                            Text(
                              '%107.0 Aşıldı',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.error,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: Row(
                            children: [
                              Expanded(
                                flex: 85,
                                child: Container(height: 8, color: AppColors.secondary),
                              ),
                              Expanded(
                                flex: 15,
                                child: Container(height: 8, color: AppColors.error),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Aksiyonlar
                    Row(
                      children: [
                        Expanded(
                          child: _NotifActionBtn(
                            label: 'Bütçeyi Güncelle',
                            isPrimary: true,
                            onTap: () {},
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _NotifActionBtn(
                            label: 'Harcamaları İncele',
                            isPrimary: false,
                            onTap: () {},
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── 2. Konut Kredisi Taksit Hatırlatma Kartı ──────────────────────────────────

class _LoanReminderCard extends StatelessWidget {
  final _NotifItem item;
  const _LoanReminderCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 5, color: AppColors.secondary),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Başlık
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppColors.secondaryContainer.withValues(alpha: 0.5),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.real_estate_agent,
                              size: 22, color: AppColors.secondary),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      item.title,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.onSurface,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: const BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: AppColors.secondary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                item.timeLabel,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.secondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Text(
                          '2 sa önce',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Açıklama
                    RichText(
                      text: const TextSpan(
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.onSurfaceVariant,
                          height: 1.5,
                        ),
                        children: [
                          TextSpan(text: 'Garanti BBVA 33. taksit tutarı ('),
                          TextSpan(
                            text: '₺18.240,00',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.onSurface,
                            ),
                          ),
                          TextSpan(
                              text: ') 3 gün sonra (15 Kasım) tahsil edilecek.'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Bakiye satırı
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.account_balance_wallet_outlined,
                            size: 20,
                            color: AppColors.onSurfaceVariant,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: const [
                                Text(
                                  'Vadesiz TL Hesabı (•••• 4012)',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.onSurface,
                                  ),
                                ),
                                Text(
                                  'Bakiye: ₺24.850,50',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppColors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: const [
                              Text(
                                'Yeterli',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.secondary,
                                ),
                              ),
                              SizedBox(width: 3),
                              Icon(Icons.check_circle, size: 15, color: AppColors.secondary),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Aksiyonlar
                    Row(
                      children: [
                        Expanded(
                          child: Material(
                            color: AppColors.secondary,
                            borderRadius: BorderRadius.circular(12),
                            child: InkWell(
                              onTap: () => HapticFeedback.lightImpact(),
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: const [
                                    Icon(Icons.bolt, size: 18, color: Colors.white),
                                    SizedBox(width: 6),
                                    Text(
                                      'Şimdi Öde',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _NotifActionBtn(
                            label: 'Hesabı Kontrol Et',
                            isPrimary: false,
                            onTap: () {},
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── 3. Spotify Abonelik Hatırlatma Kartı ─────────────────────────────────────

class _SubscriptionReminderCard extends StatelessWidget {
  final _NotifItem item;
  const _SubscriptionReminderCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Başlık
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.subscriptions_outlined,
                    size: 22, color: AppColors.onSurface),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.onSurface,
                      ),
                    ),
                    Text(
                      item.timeLabel,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Açıklama
          RichText(
            text: const TextSpan(
              style: TextStyle(
                  fontSize: 14,
                  color: AppColors.onSurfaceVariant,
                  height: 1.5),
              children: [
                TextSpan(text: 'Yarın '),
                TextSpan(
                  text: '₺89,99',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
                TextSpan(text: ' tutarındaki aylık yenileme ücreti tahsil edilecek.'),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Alt satır: kart + Yönet
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainer,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      Icon(Icons.credit_card_outlined,
                          size: 15, color: AppColors.onSurfaceVariant),
                      SizedBox(width: 5),
                      Text(
                        'Mastercard (•••• 8821)',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: () {},
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Text(
                      'Aboneliği Yönet',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.onSurface,
                      ),
                    ),
                    Icon(Icons.chevron_right, size: 16, color: AppColors.onSurface),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── 4. Haftalık Özet Insight Kartı ───────────────────────────────────────────

class _InsightNotifCard extends StatelessWidget {
  final _NotifItem item;
  const _InsightNotifCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.secondaryContainer.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.insights, size: 22, color: AppColors.secondary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.onSurface,
                      ),
                    ),
                    Text(
                      item.timeLabel,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Açıklama
          RichText(
            text: const TextSpan(
              style: TextStyle(
                  fontSize: 14,
                  color: AppColors.onSurfaceVariant,
                  height: 1.5),
              children: [
                TextSpan(text: 'Geçen haftaya göre '),
                TextSpan(
                  text: '%14 daha az',
                  style: TextStyle(
                      fontWeight: FontWeight.w700, color: AppColors.secondary),
                ),
                TextSpan(text: ' harcadınız ve toplam '),
                TextSpan(
                  text: '₺1.420',
                  style: TextStyle(
                      fontWeight: FontWeight.w700, color: AppColors.secondary),
                ),
                TextSpan(
                    text:
                        ' tasarruf ettiniz! Harika bir disiplin sergilediniz.'),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Chip'ler
          Wrap(
            spacing: 8,
            children: [
              _InsightChip(
                icon: Icons.trending_up,
                label: '+₺1.420 Tasarruf',
                bgColor: AppColors.secondaryContainer,
                fgColor: AppColors.secondary,
              ),
              _InsightChip(
                icon: Icons.arrow_downward,
                label: '%14 Düşüş',
                bgColor: AppColors.secondaryContainer.withValues(alpha: 0.4),
                fgColor: AppColors.secondary,
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Raporu Görüntüle
          Material(
            color: AppColors.surfaceContainer,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              onTap: () {},
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    Icon(Icons.analytics_outlined, size: 18, color: AppColors.onSurface),
                    SizedBox(width: 6),
                    Text(
                      'Raporu Görüntüle',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InsightChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color bgColor;
  final Color fgColor;

  const _InsightChip({
    required this.icon,
    required this.label,
    required this.bgColor,
    required this.fgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: fgColor),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: fgColor,
            ),
          ),
        ],
      ),
    );
  }
}

// ── 5. Güvenlik / Cihaz Kartı ─────────────────────────────────────────────────

class _SecurityNotifCard extends StatelessWidget {
  final _NotifItem item;
  const _SecurityNotifCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.phonelink_lock_outlined,
                    size: 20, color: AppColors.onSurfaceVariant),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.onSurface,
                      ),
                    ),
                    Text(
                      item.timeLabel,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'iPhone 15 Pro cihazından çevrimdışı yedekleme senkronize edildi.',
            style: TextStyle(
              fontSize: 14,
              color: AppColors.onSurfaceVariant,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Tercihler Giriş Kartı ─────────────────────────────────────────────────────

class _PreferencesEntryCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: () => HapticFeedback.lightImpact(),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.tune, size: 22, color: AppColors.onSurface),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      'Bildirim Tercihleri',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.onSurface,
                      ),
                    ),
                    Text(
                      'Bütçe eşikleri, harcama uyarıları ve kanallar',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right,
                  size: 24, color: AppColors.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Ortak Aksiyon Butonu ──────────────────────────────────────────────────────

class _NotifActionBtn extends StatelessWidget {
  final String label;
  final bool isPrimary;
  final VoidCallback onTap;

  const _NotifActionBtn({
    required this.label,
    required this.isPrimary,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isPrimary ? AppColors.onSurface : AppColors.surfaceContainer,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 11),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: isPrimary ? Colors.white : AppColors.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── More Menu Satırı ──────────────────────────────────────────────────────────

class _MoreMenuRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _MoreMenuRow({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
          child: Row(
            children: [
              Icon(icon, size: 22, color: AppColors.onSurfaceVariant),
              const SizedBox(width: 14),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: AppColors.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
