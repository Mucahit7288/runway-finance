import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/calculation_utils.dart';
import '../providers/subscriptions_provider.dart';
import '../../transactions/providers/account_provider.dart';

// ═══════════════════════════════════════════════════════════
//  Popüler Servis Modeli
// ═══════════════════════════════════════════════════════════
class _PopularService {
  final String name;
  final String shortLabel;
  final String subLabel;
  final String category;
  final double monthlyPrice;
  final IconData icon;
  final Color iconColor;

  const _PopularService({
    required this.name,
    required this.shortLabel,
    required this.subLabel,
    required this.category,
    required this.monthlyPrice,
    required this.icon,
    required this.iconColor,
  });
}

const _popularServices = [
  _PopularService(
    name: 'Spotify',
    shortLabel: 'Spotify',
    subLabel: 'Müzik',
    category: 'Müzik & Yayın',
    monthlyPrice: 89.99,
    icon: Icons.graphic_eq,
    iconColor: AppColors.secondaryContainer,
  ),
  _PopularService(
    name: 'Netflix',
    shortLabel: 'Netflix',
    subLabel: 'Dizi & Film',
    category: 'Film & Dizi',
    monthlyPrice: 149.99,
    icon: Icons.movie,
    iconColor: Color(0xFFF23D5C),
  ),
  _PopularService(
    name: 'YouTube Premium',
    shortLabel: 'YouTube',
    subLabel: 'Premium',
    category: 'Video & Eğlence',
    monthlyPrice: 79.99,
    icon: Icons.play_circle,
    iconColor: AppColors.error,
  ),
  _PopularService(
    name: 'Apple iCloud+',
    shortLabel: 'iCloud+',
    subLabel: 'Depolama',
    category: 'Bulut & Depolama',
    monthlyPrice: 39.99,
    icon: Icons.cloud,
    iconColor: Color(0xFF565E74),
  ),
  _PopularService(
    name: 'ChatGPT Plus',
    shortLabel: 'ChatGPT',
    subLabel: 'Plus',
    category: 'Yapay Zeka',
    monthlyPrice: 649.00,
    icon: Icons.auto_awesome,
    iconColor: AppColors.secondary,
  ),
  _PopularService(
    name: 'MACFit Spor',
    shortLabel: 'MACFit',
    subLabel: 'Kulüp',
    category: 'Spor & Sağlık',
    monthlyPrice: 850.00,
    icon: Icons.fitness_center,
    iconColor: AppColors.onSurface,
  ),
];

// ═══════════════════════════════════════════════════════════
//  YENİ ABONELİK EKRANI
// ═══════════════════════════════════════════════════════════
class AddSubscriptionScreen extends ConsumerStatefulWidget {
  final SubscriptionItem? itemToEdit;

  const AddSubscriptionScreen({super.key, this.itemToEdit});

  @override
  ConsumerState<AddSubscriptionScreen> createState() =>
      _AddSubscriptionScreenState();
}

class _AddSubscriptionScreenState
    extends ConsumerState<AddSubscriptionScreen> {
  // ── State ─────────────────────────────────────────────
  _PopularService? _selectedService;
  bool _isCustom = false;
  bool _isYearly = false;
  bool _reminderEnabled = true;
  bool _autoLogEnabled = true;
  bool _isSaving = false;
  bool _saved = false;

  int? _selectedAccountId;
  String? _selectedAccountName;
  double? _selectedAccountBalance;

  late final TextEditingController _nameCtrl;
  late final TextEditingController _amountCtrl;
  late DateTime _paymentDate;

  // ── Computed ──────────────────────────────────────────
  double get _monthlyAmount {
    final raw = _amountCtrl.text.replaceAll('.', '').replaceAll(',', '.');
    return double.tryParse(raw) ?? 0.0;
  }

  int get _paymentDay => _paymentDate.day;

  String get _categoryLabel {
    if (_isCustom) return 'Özel Servis';
    return _selectedService?.category ?? 'Diğer';
  }

  String get _daysUntilLabel {
    final now = DateTime.now();
    final diff = _paymentDate.difference(DateTime(now.year, now.month, now.day)).inDays;
    if (diff == 0) return 'Bugün';
    if (diff == 1) return 'Yarın';
    if (diff < 0) return '${(-diff)} gün önce';
    return '$diff gün sonra';
  }

  // ── Lifecycle ─────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    final edit = widget.itemToEdit;
    if (edit != null) {
      _selectedAccountId = edit.accountId;
      _selectedAccountName = edit.accountName;
      _nameCtrl = TextEditingController(text: edit.name);
      _amountCtrl = TextEditingController(
        text: edit.amount.toStringAsFixed(2).replaceAll('.', ','),
      );
      final now = DateTime.now();
      _paymentDate = DateTime(now.year, now.month, edit.paymentDay);
      if (_paymentDate.isBefore(now)) {
        _paymentDate = DateTime(now.year, now.month + 1, edit.paymentDay);
      }
    } else {
      // Varsayılan: Spotify seçili
      _selectedService = _popularServices.first;
      _nameCtrl = TextEditingController(text: _popularServices.first.name);
      _amountCtrl = TextEditingController(
        text: _formatAmount(_popularServices.first.monthlyPrice),
      );
      _paymentDate = DateTime.now().add(const Duration(days: 4));
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  // ── Helpers ───────────────────────────────────────────
  String _formatAmount(double v) {
    final str = v.toStringAsFixed(2);
    final parts = str.split('.');
    return '${parts[0]},${parts[1]}';
  }

  void _selectService(_PopularService svc) {
    HapticFeedback.selectionClick();
    setState(() {
      _selectedService = svc;
      _isCustom = false;
      _nameCtrl.text = svc.name;
      // Yıllık modda çarpı 10 fiyat uygula (HTML mantığı)
      final price = _isYearly ? svc.monthlyPrice * 10 : svc.monthlyPrice;
      _amountCtrl.text = _formatAmount(price);
    });
  }

  void _selectCustom() {
    HapticFeedback.selectionClick();
    setState(() {
      _selectedService = null;
      _isCustom = true;
      _nameCtrl.clear();
      _amountCtrl.clear();
    });
    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted) FocusScope.of(context).requestFocus(_nameFocus);
    });
  }

  final _nameFocus = FocusNode();

  void _toggleCycle() {
    HapticFeedback.lightImpact();
    setState(() {
      _isYearly = !_isYearly;
      if (_selectedService != null) {
        final price = _isYearly
            ? _selectedService!.monthlyPrice * 10
            : _selectedService!.monthlyPrice;
        _amountCtrl.text = _formatAmount(price);
      }
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _paymentDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(
            primary: AppColors.onSurface,
            onPrimary: Colors.white,
            surface: AppColors.surfaceContainerLowest,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _paymentDate = picked);
  }

  String _formatDateLabel(DateTime d) {
    const months = [
      '', 'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
      'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık',
    ];
    return '${d.day} ${months[d.month]} ${d.year}';
  }

  // ── Hesap Seçici ───────────────────────────────────────
  void _pickAccount(List<AccountItem> accounts) {
    HapticFeedback.selectionClick();
    if (accounts.isEmpty) {
      showModalBottomSheet(
        context: context,
        backgroundColor: AppColors.surfaceContainerLowest,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (ctx) => Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.surfaceContainerHigh,
                ),
                child: const Icon(
                  Icons.account_balance_wallet_outlined,
                  size: 24,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Henüz Hesap Eklenmedi',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Abonelik ödemelerinizi takip edebilmek ve bakiyeden otomatik düşebilmek için lütfen önce Cüzdan sekmesinden bir hesap ekleyin.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.onSurface,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Anladım'),
                ),
              ),
            ],
          ),
        ),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Ödeme Yapılacak Hesabı Seçin',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.onSurface,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: AppColors.surfaceVariant),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: accounts.length,
                  separatorBuilder: (_, _) =>
                      const Divider(height: 1, indent: 64, color: AppColors.surfaceVariant),
                  itemBuilder: (_, i) {
                    final acc = accounts[i];
                    final isSelected = acc.id == _selectedAccountId;
                    return ListTile(
                      leading: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isSelected
                              ? AppColors.secondaryFixed
                              : AppColors.surfaceContainerHigh,
                        ),
                        child: Icon(acc.icon, size: 20, color: AppColors.onSurface),
                      ),
                      title: Text(
                        acc.name,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                          color: AppColors.onSurface,
                        ),
                      ),
                      subtitle: Text(
                        acc.type,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            CalculationUtils.formatCurrency(acc.balance),
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: isSelected ? AppColors.secondary : AppColors.onSurface,
                            ),
                          ),
                          if (isSelected) ...[
                            const SizedBox(width: 8),
                            const Icon(Icons.check_circle, size: 18, color: AppColors.secondary),
                          ],
                        ],
                      ),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() {
                          _selectedAccountId = acc.id;
                          _selectedAccountName = acc.name;
                          _selectedAccountBalance = acc.balance;
                        });
                        Navigator.pop(ctx);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Kaydet ───────────────────────────────────────────
  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Servis adı boş bırakılamaz.')),
      );
      return;
    }
    if (_monthlyAmount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen geçerli bir tutar girin.')),
      );
      return;
    }

    HapticFeedback.mediumImpact();
    setState(() => _isSaving = true);

    final notifier = ref.read(subscriptionsProvider.notifier);
    final item = SubscriptionItem(
      id: widget.itemToEdit?.id ?? '',
      name: name,
      emoji: _selectedService == null ? '📦' : _emojiForService(_selectedService!),
      category: _categoryLabel,
      amount: _monthlyAmount,
      paymentDay: _paymentDay,
      reminderEnabled: _reminderEnabled,
      accountId: _selectedAccountId,
      accountName: _selectedAccountName,
    );

    if (widget.itemToEdit != null) {
      await notifier.updateSubscription(item.copyWith(id: widget.itemToEdit!.id));
    } else {
      await notifier.addSubscription(item);
    }

    await Future.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;

    setState(() {
      _isSaving = false;
      _saved = true;
    });

    await Future.delayed(const Duration(milliseconds: 500));
    if (mounted) Navigator.of(context).pop();
  }

  String _emojiForService(_PopularService svc) {
    if (svc.name.contains('Spotify')) return '🎵';
    if (svc.name.contains('Netflix')) return '🎬';
    if (svc.name.contains('YouTube')) return '▶️';
    if (svc.name.contains('iCloud')) return '☁️';
    if (svc.name.contains('ChatGPT')) return '🤖';
    if (svc.name.contains('MACFit')) return '💪';
    return '📦';
  }

  // ═══════════════════════════════════════════════════════════
  //  BUILD
  // ═══════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final accounts = ref.watch(accountsProvider);

    // İlk hesap otomatik seçilebilir eğer kullanıcı daha önce seçmediyse ve hesap varsa
    if (_selectedAccountId == null && accounts.isNotEmpty && widget.itemToEdit == null) {
      _selectedAccountId = accounts.first.id;
      _selectedAccountName = accounts.first.name;
      _selectedAccountBalance = accounts.first.balance;
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Hızlı Seçim (Popüler Servisler)
              _ServiceCarousel(
                selected: _selectedService,
                isCustom: _isCustom,
                onSelect: _selectService,
                onCustom: _selectCustom,
              ),
              const SizedBox(height: 16),

              // 2. Abonelik Tutarı Hero Kartı
              _AmountCard(
                amountCtrl: _amountCtrl,
                isYearly: _isYearly,
                onToggleCycle: _toggleCycle,
              ),
              const SizedBox(height: 16),

              // 3. Detay Formu
              _DetailsCard(
                nameCtrl: _nameCtrl,
                nameFocus: _nameFocus,
                categoryLabel: _categoryLabel,
                paymentDate: _paymentDate,
                daysUntilLabel: _daysUntilLabel,
                formatDate: _formatDateLabel,
                onPickDate: _pickDate,
                selectedAccountName: _selectedAccountName,
                selectedAccountBalance: _selectedAccountBalance,
                hasAccounts: accounts.isNotEmpty,
                onPickAccount: () => _pickAccount(accounts),
              ),
              const SizedBox(height: 16),

              // 4. Akıllı Takip & Bildirimler
              _AutomationCard(
                reminderEnabled: _reminderEnabled,
                autoLogEnabled: _autoLogEnabled,
                onToggleReminder: () => setState(() => _reminderEnabled = !_reminderEnabled),
                onToggleAutoLog: () => setState(() => _autoLogEnabled = !_autoLogEnabled),
              ),
              const SizedBox(height: 24),

              // 5. Kaydet Butonu
              _SaveButton(
                isSaving: _isSaving,
                isSaved: _saved,
                isEdit: widget.itemToEdit != null,
                onTap: _save,
              ),
              const SizedBox(height: 12),

              // 6. Alt not
              const Center(
                child: Text(
                  'Abonelik istediğiniz an dondurulabilir veya iptal edilebilir.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    letterSpacing: 0.3,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: AppColors.surface.withValues(alpha: 0.90),
      elevation: 0,
      scrolledUnderElevation: 1,
      shadowColor: AppColors.outlineVariant.withValues(alpha: 0.3),
      leading: IconButton(
        icon: const Icon(Icons.close, size: 24, color: AppColors.onSurface),
        onPressed: () => Navigator.of(context).pop(),
        tooltip: 'Kapat',
      ),
      title: Text(
        widget.itemToEdit != null ? 'Aboneliği Düzenle' : 'Yeni Abonelik',
        style: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: AppColors.onSurface,
        ),
      ),
      centerTitle: true,
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 16),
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
}

// ── 1. Popüler Servis Karuzeli ─────────────────────────────────────────────────

class _ServiceCarousel extends StatelessWidget {
  final _PopularService? selected;
  final bool isCustom;
  final ValueChanged<_PopularService> onSelect;
  final VoidCallback onCustom;

  const _ServiceCarousel({
    required this.selected,
    required this.isCustom,
    required this.onSelect,
    required this.onCustom,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Başlık satırı
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'HIZLI SEÇİM (POPÜLER SERVİSLER)',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.6,
                color: AppColors.onSurfaceVariant,
              ),
            ),
            const Text(
              'Tümünü Gör',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.secondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // Yatay kaydırılabilir servis listesi
        SizedBox(
          height: 70,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.zero,
            children: [
              ..._popularServices.map((svc) {
                final isSelected = selected == svc;
                return Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: _ServicePill(
                    service: svc,
                    isSelected: isSelected,
                    onTap: () => onSelect(svc),
                  ),
                );
              }),
              // Özel Servis
              _CustomServicePill(
                isSelected: isCustom,
                onTap: onCustom,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ServicePill extends StatelessWidget {
  final _PopularService service;
  final bool isSelected;
  final VoidCallback onTap;

  const _ServicePill({
    required this.service,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.onSurface : AppColors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isSelected ? 0.12 : 0.04),
              blurRadius: isSelected ? 10 : 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // İkon kutusu
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: isSelected
                    ? Colors.white.withValues(alpha: 0.15)
                    : AppColors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                service.icon,
                size: 16,
                color: isSelected ? Colors.white : service.iconColor,
              ),
            ),
            const SizedBox(width: 8),
            // Ad + alt etiket
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  service.shortLabel,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: isSelected ? Colors.white : AppColors.onSurface,
                  ),
                ),
                Text(
                  service.subLabel,
                  style: TextStyle(
                    fontSize: 11,
                    color: isSelected
                        ? Colors.white.withValues(alpha: 0.7)
                        : AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CustomServicePill extends StatelessWidget {
  final bool isSelected;
  final VoidCallback onTap;

  const _CustomServicePill({required this.isSelected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.onSurface : AppColors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.add_circle_outlined,
              size: 18,
              color: isSelected ? Colors.white : AppColors.onSurfaceVariant,
            ),
            const SizedBox(width: 6),
            Text(
              'Özel Servis',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: isSelected ? Colors.white : AppColors.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── 2. Tutar Hero Kartı ───────────────────────────────────────────────────────

class _AmountCard extends StatelessWidget {
  final TextEditingController amountCtrl;
  final bool isYearly;
  final VoidCallback onToggleCycle;

  const _AmountCard({
    required this.amountCtrl,
    required this.isYearly,
    required this.onToggleCycle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Başlık + TRY rozet
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'ABONELİK TUTARI',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.6,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.secondary,
                      ),
                    ),
                    const SizedBox(width: 5),
                    const Text(
                      '₺ TRY',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Büyük tutar alanı
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              const Text(
                '₺',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onSurface,
                ),
              ),
              const SizedBox(width: 4),
              SizedBox(
                width: 180,
                child: TextField(
                  controller: amountCtrl,
                  textAlign: TextAlign.center,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 38,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -1.0,
                    color: AppColors.onSurface,
                  ),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    hintText: '0,00',
                    hintStyle: TextStyle(
                      fontSize: 38,
                      fontWeight: FontWeight.w700,
                      color: AppColors.outlineVariant,
                    ),
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Aylık / Yıllık seçici
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _CyclePill(
                    label: 'Aylık',
                    badge: null,
                    isSelected: !isYearly,
                    onTap: isYearly ? onToggleCycle : null,
                  ),
                ),
                Expanded(
                  child: _CyclePill(
                    label: 'Yıllık',
                    badge: '%15 İndirim',
                    isSelected: isYearly,
                    onTap: !isYearly ? onToggleCycle : null,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CyclePill extends StatelessWidget {
  final String label;
  final String? badge;
  final bool isSelected;
  final VoidCallback? onTap;

  const _CyclePill({
    required this.label,
    this.badge,
    required this.isSelected,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.onSurface : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  )
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: isSelected ? Colors.white : AppColors.onSurfaceVariant,
              ),
            ),
            if (badge != null) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.secondaryContainer,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  badge!,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.secondary,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── 3. Detay Formu Kartı ──────────────────────────────────────────────────────

class _DetailsCard extends StatelessWidget {
  final TextEditingController nameCtrl;
  final FocusNode nameFocus;
  final String categoryLabel;
  final DateTime paymentDate;
  final String daysUntilLabel;
  final String Function(DateTime) formatDate;
  final VoidCallback onPickDate;
  final String? selectedAccountName;
  final double? selectedAccountBalance;
  final bool hasAccounts;
  final VoidCallback onPickAccount;

  const _DetailsCard({
    required this.nameCtrl,
    required this.nameFocus,
    required this.categoryLabel,
    required this.paymentDate,
    required this.daysUntilLabel,
    required this.formatDate,
    required this.onPickDate,
    this.selectedAccountName,
    this.selectedAccountBalance,
    required this.hasAccounts,
    required this.onPickAccount,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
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
          // Servis Adı
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'SERVİS / ABONELİK ADI',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.label_outline, size: 12, color: AppColors.secondary),
                    const SizedBox(width: 4),
                    Text(
                      categoryLabel,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: nameCtrl,
                    focusNode: nameFocus,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: AppColors.onSurface,
                    ),
                    decoration: const InputDecoration(
                      hintText: 'Örn: Spotify Aile Planı',
                      hintStyle: TextStyle(
                        fontSize: 15,
                        color: AppColors.outline,
                      ),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () => nameCtrl.clear(),
                  child: const Icon(
                    Icons.cancel_outlined,
                    size: 18,
                    color: AppColors.outline,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Ödeme Tarihi
          _FormRow(
            icon: Icons.calendar_today_outlined,
            label: 'İLK / SIRADAKİ ÖDEME',
            value: formatDate(paymentDate),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    daysUntilLabel,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.chevron_right, size: 18, color: AppColors.outline),
              ],
            ),
            onTap: onPickDate,
          ),
          const SizedBox(height: 8),

          // Ödeme Hesabı (Dinamik ve Aktif)
          _FormRow(
            icon: Icons.account_balance_wallet_outlined,
            label: 'ÖDEME YAPILACAK HESAP',
            value: selectedAccountName ?? (hasAccounts ? 'Hesap Seçin' : 'Hesap Bulunmuyor'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (selectedAccountBalance != null)
                  Text(
                    CalculationUtils.formatCurrency(selectedAccountBalance!),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.onSurfaceVariant,
                    ),
                  )
                else if (!hasAccounts)
                  const Text(
                    'Hesap Ekle',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.secondary,
                    ),
                  ),
                const SizedBox(width: 4),
                const Icon(Icons.expand_more, size: 18, color: AppColors.outline),
              ],
            ),
            onTap: onPickAccount,
          ),
        ],
      ),
    );
  }
}

class _FormRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Widget trailing;
  final VoidCallback onTap;

  const _FormRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.trailing,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              // İkon
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 20, color: AppColors.onSurface),
              ),
              const SizedBox(width: 12),

              // Label + Value
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.4,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ],
                ),
              ),

              trailing,
            ],
          ),
        ),
      ),
    );
  }
}

// ── 4. Akıllı Takip & Bildirimler Kartı ──────────────────────────────────────

class _AutomationCard extends StatelessWidget {
  final bool reminderEnabled;
  final bool autoLogEnabled;
  final VoidCallback onToggleReminder;
  final VoidCallback onToggleAutoLog;

  const _AutomationCard({
    required this.reminderEnabled,
    required this.autoLogEnabled,
    required this.onToggleReminder,
    required this.onToggleAutoLog,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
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
          // Başlık
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Text(
                'AKILLI TAKİP VE BİLDİRİMLER',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.6,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              Icon(Icons.verified, size: 16, color: AppColors.secondary),
            ],
          ),
          const SizedBox(height: 14),

          // Hatırlatıcı toggle
          _ToggleRow(
            icon: Icons.notifications_active_outlined,
            title: 'Yenilemeden 2 gün önce uyar',
            subtitle: 'Ön bildirim ve limit kontrolü',
            value: reminderEnabled,
            onToggle: onToggleReminder,
          ),
          const SizedBox(height: 4),

          Container(height: 1, color: AppColors.surfaceContainer),
          const SizedBox(height: 4),

          // Otomatik gider toggle
          _ToggleRow(
            icon: Icons.receipt_long_outlined,
            title: 'Otomatik Gider Olarak Kaydet',
            subtitle: 'Hesap bakiyesinden senkron düşer',
            value: autoLogEnabled,
            onToggle: onToggleAutoLog,
          ),
          const SizedBox(height: 12),

          // Bilgi banner
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Icon(
                  Icons.lightbulb_outlined,
                  size: 18,
                  color: AppColors.onSurface,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Abonelik yenilenme günü geldiğinde işlem otomatik kaydedilir ve aylık bütçe grafiğiniz güncellenir.',
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.5,
                      color: AppColors.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final VoidCallback onToggle;

  const _ToggleRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 18, color: AppColors.onSurface),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.onSurface,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          // Custom Toggle
          GestureDetector(
            onTap: () {
              HapticFeedback.lightImpact();
              onToggle();
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 44,
              height: 24,
              decoration: BoxDecoration(
                color: value ? AppColors.onSurface : AppColors.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 200),
                alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  margin: const EdgeInsets.all(2),
                  width: 20,
                  height: 20,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black26,
                        blurRadius: 4,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── 5. Kaydet Butonu ──────────────────────────────────────────────────────────

class _SaveButton extends StatelessWidget {
  final bool isSaving;
  final bool isSaved;
  final bool isEdit;
  final VoidCallback onTap;

  const _SaveButton({
    required this.isSaving,
    required this.isSaved,
    required this.isEdit,
    required this.onTap,
  });

  String get _label {
    if (isSaved) return 'Abonelik Kaydedildi!';
    if (isSaving) return 'Kaydediliyor...';
    return isEdit ? 'Değişiklikleri Kaydet' : 'Aboneliği Kaydet';
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      width: double.infinity,
      height: 56,
      decoration: BoxDecoration(
        color: isSaved ? AppColors.secondary : AppColors.onSurface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: (isSaving || isSaved) ? null : onTap,
          borderRadius: BorderRadius.circular(16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isSaving)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              else if (isSaved)
                const Icon(Icons.done_all, size: 22, color: Colors.white)
              else
                const Icon(Icons.check_circle_outlined, size: 22, color: Colors.white),
              const SizedBox(width: 8),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: Text(
                  _label,
                  key: ValueKey(_label),
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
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
