import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../providers/subscriptions_provider.dart';
import '../../transactions/providers/account_provider.dart';
import 'widgets/add_sub_account_sheet.dart';
import 'widgets/add_sub_amount_card.dart';
import 'widgets/add_sub_automation_card.dart';
import 'widgets/add_sub_details_card.dart';
import 'widgets/add_sub_save_button.dart';
import 'widgets/add_sub_service_carousel.dart';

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
  PopularService? _selectedService;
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
  final FocusNode _nameFocus = FocusNode();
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
    final diff =
        _paymentDate.difference(DateTime(now.year, now.month, now.day)).inDays;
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
      _selectedService = popularServices.first;
      _nameCtrl = TextEditingController(text: popularServices.first.name);
      _amountCtrl = TextEditingController(
        text: _formatAmount(popularServices.first.monthlyPrice),
      );
      _paymentDate = DateTime.now().add(const Duration(days: 4));
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _amountCtrl.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  // ── Helpers ───────────────────────────────────────────
  String _formatAmount(double v) {
    final str = v.toStringAsFixed(2);
    final parts = str.split('.');
    return '${parts[0]},${parts[1]}';
  }

  void _selectService(PopularService svc) {
    HapticFeedback.selectionClick();
    setState(() {
      _selectedService = svc;
      _isCustom = false;
      _nameCtrl.text = svc.name;
      // Yıllık modda çarpı 10 fiyat uygula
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
      '',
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
    return '${d.day} ${months[d.month]} ${d.year}';
  }

  void _pickAccount(List<AccountItem> accounts) {
    showAddSubAccountPickerSheet(
      context: context,
      accounts: accounts,
      selectedAccountId: _selectedAccountId,
      onSelected: (acc) {
        setState(() {
          _selectedAccountId = acc.id;
          _selectedAccountName = acc.name;
          _selectedAccountBalance = acc.balance;
        });
      },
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
      emoji: _selectedService?.emoji ?? '📦',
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

  // ═══════════════════════════════════════════════════════════
  //  BUILD
  // ═══════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final accounts = ref.watch(accountsProvider);

    // İlk hesap otomatik seçilebilir eğer kullanıcı daha önce seçmediyse ve hesap varsa
    if (_selectedAccountId == null &&
        accounts.isNotEmpty &&
        widget.itemToEdit == null) {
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
              AddSubServiceCarousel(
                selected: _selectedService,
                isCustom: _isCustom,
                onSelect: _selectService,
                onCustom: _selectCustom,
              ),
              const SizedBox(height: 16),

              // 2. Abonelik Tutarı Hero Kartı
              AddSubAmountCard(
                amountCtrl: _amountCtrl,
                isYearly: _isYearly,
                onToggleCycle: _toggleCycle,
              ),
              const SizedBox(height: 16),

              // 3. Detay Formu
              AddSubDetailsCard(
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
              AddSubAutomationCard(
                reminderEnabled: _reminderEnabled,
                autoLogEnabled: _autoLogEnabled,
                onToggleReminder: () =>
                    setState(() => _reminderEnabled = !_reminderEnabled),
                onToggleAutoLog: () =>
                    setState(() => _autoLogEnabled = !_autoLogEnabled),
              ),
              const SizedBox(height: 24),

              // 5. Kaydet Butonu
              AddSubSaveButton(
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
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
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
