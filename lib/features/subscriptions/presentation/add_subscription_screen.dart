import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/theme_colors.dart';
import '../../../core/utils/app_toast.dart';
import '../data/subscription_brand_catalog.dart';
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

  late String _selectedIconKey;
  late String _selectedColorHex;
  bool _hasManualStyleOverride = false;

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
    if (_selectedService != null) return _selectedService!.category;
    final matched = matchSubscriptionBrand(_nameCtrl.text);
    if (matched != null) return matched.category;
    return _isCustom ? 'Özel Servis' : 'Diğer';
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
      _reminderEnabled = edit.reminderEnabled;
      _nameCtrl = TextEditingController(text: edit.name);
      _amountCtrl = TextEditingController(
        text: edit.amount.toStringAsFixed(2).replaceAll('.', ','),
      );
      final now = DateTime.now();
      _paymentDate = DateTime(now.year, now.month, edit.paymentDay);
      if (_paymentDate.isBefore(now)) {
        _paymentDate = DateTime(now.year, now.month + 1, edit.paymentDay);
      }
      final style = resolveSubscriptionStyle(
        name: edit.name,
        iconKey: edit.iconKey,
        colorHex: edit.colorHex,
      );
      _selectedIconKey = style.iconKey;
      _selectedColorHex = style.colorHex;
      _hasManualStyleOverride = edit.iconKey != null || edit.colorHex != null;
      _selectedService = popularServices
          .where((s) => s.name.toLowerCase() == edit.name.toLowerCase())
          .firstOrNull;
    } else {
      // Varsayılan: Spotify seçili
      final first = popularServices.first;
      _selectedService = first;
      _nameCtrl = TextEditingController(text: first.name);
      _amountCtrl = TextEditingController(
        text: _formatAmount(first.monthlyPrice),
      );
      _paymentDate = DateTime.now().add(const Duration(days: 4));
      final style = resolveSubscriptionStyle(
        name: first.name,
        iconKey: first.iconKey,
        colorHex: first.colorHex,
      );
      _selectedIconKey = style.iconKey;
      _selectedColorHex = style.colorHex;
    }
    _nameCtrl.addListener(_handleNameChanged);
  }

  void _handleNameChanged() {
    if (!mounted || _hasManualStyleOverride || _selectedService != null) return;
    final matched = matchSubscriptionBrand(_nameCtrl.text);
    if (matched != null &&
        (matched.iconKey != _selectedIconKey ||
            matched.colorHex != _selectedColorHex)) {
      setState(() {
        _selectedIconKey = matched.iconKey;
        _selectedColorHex = matched.colorHex;
      });
    }
  }

  @override
  void dispose() {
    _nameCtrl.removeListener(_handleNameChanged);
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
    final style = resolveSubscriptionStyle(
      name: svc.name,
      iconKey: svc.iconKey,
      colorHex: svc.colorHex,
    );
    setState(() {
      _selectedService = svc;
      _isCustom = false;
      _hasManualStyleOverride = false;
      _selectedIconKey = style.iconKey;
      _selectedColorHex = style.colorHex;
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
      _hasManualStyleOverride = false;
      _selectedIconKey = kDefaultSubscriptionIconKey;
      _selectedColorHex = kDefaultSubscriptionColorHex;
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
          colorScheme: Theme.of(ctx).colorScheme.copyWith(
                primary: ctx.primaryButtonBg,
                onPrimary: ctx.primaryButtonFg,
                surface: ctx.cardColor,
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
      AppToast.showWarning(context, 'Servis adı boş bırakılamaz.');
      return;
    }
    if (_monthlyAmount <= 0) {
      AppToast.showWarning(context, 'Lütfen geçerli bir tutar girin.');
      return;
    }

    HapticFeedback.mediumImpact();
    setState(() => _isSaving = true);

    final notifier = ref.read(subscriptionsProvider.notifier);
    final item = SubscriptionItem(
      id: widget.itemToEdit?.id ?? '',
      name: name,
      emoji: _selectedService?.emoji ?? widget.itemToEdit?.emoji ?? '📦',
      category: _categoryLabel,
      amount: _monthlyAmount,
      paymentDay: _paymentDay,
      reminderEnabled: _reminderEnabled,
      accountId: _selectedAccountId,
      accountName: _selectedAccountName,
      iconKey: _selectedIconKey,
      colorHex: _selectedColorHex,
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
      backgroundColor: context.bgColor,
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

              // 3b. İkon ve Renk Seçici
              _AddSubStylePickerCard(
                selectedIconKey: _selectedIconKey,
                selectedColorHex: _selectedColorHex,
                previewTitle: _nameCtrl.text.trim().isNotEmpty
                    ? _nameCtrl.text.trim()
                    : 'Özel Abonelik',
                onSelectColor: (hex) {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _selectedColorHex = hex;
                    _hasManualStyleOverride = true;
                  });
                },
                onSelectIcon: (key) {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _selectedIconKey = key;
                    _hasManualStyleOverride = true;
                  });
                },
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
              Center(
                child: Text(
                  'Abonelik istediğiniz an dondurulabilir veya iptal edilebilir.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    letterSpacing: 0.3,
                    color: context.textMuted,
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
      backgroundColor: context.bgColor.withValues(alpha: 0.90),
      elevation: 0,
      scrolledUnderElevation: 1,
      shadowColor: context.borderSubtle.withValues(alpha: 0.3),
      leading: IconButton(
        icon: Icon(Icons.close, size: 24, color: context.textPrimary),
        onPressed: () => Navigator.of(context).pop(),
        tooltip: 'Kapat',
      ),
      title: Text(
        widget.itemToEdit != null ? 'Aboneliği Düzenle' : 'Yeni Abonelik',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: context.textPrimary,
        ),
      ),
      centerTitle: true,
    );
  }
}

class _AddSubStylePickerCard extends StatelessWidget {
  final String selectedIconKey;
  final String selectedColorHex;
  final String previewTitle;
  final ValueChanged<String> onSelectColor;
  final ValueChanged<String> onSelectIcon;

  const _AddSubStylePickerCard({
    required this.selectedIconKey,
    required this.selectedColorHex,
    required this.previewTitle,
    required this.onSelectColor,
    required this.onSelectIcon,
  });

  @override
  Widget build(BuildContext context) {
    final activeColor = colorFromHex(selectedColorHex);
    final activeIcon = kSubscriptionIconOptions[selectedIconKey] ??
        Icons.subscriptions_outlined;
    final palette = [
      if (!kSubscriptionColorPalette.contains(selectedColorHex.toUpperCase()))
        selectedColorHex.toUpperCase(),
      ...kSubscriptionColorPalette,
    ];
    final iconEntries = kSubscriptionIconOptions.entries.toList();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.cardColor,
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
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: activeColor.withValues(
                    alpha: context.isDark ? 0.22 : 0.13,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: activeColor.withValues(alpha: 0.28),
                    width: 1,
                  ),
                ),
                child: Icon(activeIcon, size: 20, color: activeColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'İKON VE RENK',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                        color: context.textMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      previewTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: context.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Renk çemberleri
          SizedBox(
            height: 34,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: palette.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final hex = palette[index];
                final color = colorFromHex(hex);
                final isSelected =
                    hex.toUpperCase() == selectedColorHex.toUpperCase();
                return GestureDetector(
                  onTap: () => onSelectColor(hex),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: color,
                      border: Border.all(
                        color: isSelected
                            ? context.textPrimary
                            : Colors.transparent,
                        width: 2.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: color.withValues(alpha: isSelected ? 0.4 : 0.18),
                          blurRadius: isSelected ? 8 : 3,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: isSelected
                        ? const Icon(
                            Icons.check,
                            size: 16,
                            color: Colors.white,
                          )
                        : null,
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          // İkon çipleri
          SizedBox(
            height: 42,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: iconEntries.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final entry = iconEntries[index];
                final isSelected = entry.key == selectedIconKey;
                return GestureDetector(
                  onTap: () => onSelectIcon(entry.key),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? activeColor.withValues(
                              alpha: context.isDark ? 0.24 : 0.14,
                            )
                          : context.surfaceLowColor,
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(
                        color: isSelected
                            ? activeColor
                            : (context.isDark
                                ? context.borderSubtle
                                : AppColors.surfaceVariant),
                        width: isSelected ? 1.4 : 1,
                      ),
                    ),
                    child: Icon(
                      entry.value,
                      size: 20,
                      color: isSelected ? activeColor : context.textMuted,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
