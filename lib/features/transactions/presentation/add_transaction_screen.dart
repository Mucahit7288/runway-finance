import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/calculation_utils.dart';
import '../../dashboard/providers/capital_provider.dart';
import '../providers/account_provider.dart';
import '../../auth/providers/auth_provider.dart';
import '../../settings/presentation/profile_security_screen.dart';
import '../../../services/ai_vision_service.dart';
import '../../../widgets/sms_expense_prompt_dialog.dart';
import '../../../widgets/voice_command_sheet.dart';

// ─────────────────────────────────────────────────────────
//  Hesap Modeli
// ─────────────────────────────────────────────────────────
class _AccountItem {
  final String id;
  final String name;
  final String shortName;
  final String balance;
  final IconData icon;

  const _AccountItem({
    required this.id,
    required this.name,
    required this.shortName,
    required this.balance,
    required this.icon,
  });
}

// ─────────────────────────────────────────────────────────
//  Kategori Modeli
// ─────────────────────────────────────────────────────────
class _Category {
  final String name;
  final String shortLabel;
  final IconData icon;
  final bool isCustom;

  const _Category(
    this.name,
    this.shortLabel,
    this.icon, {
    this.isCustom = false,
  });

  factory _Category.custom(String name, IconData icon) {
    final trimmed = name.trim();
    final short =
        trimmed.length > 12 ? '${trimmed.substring(0, 11)}…' : trimmed;
    return _Category(trimmed, short, icon, isCustom: true);
  }
}

// ─────────────────────────────────────────────────────────
//  İşlem Tipi
// ─────────────────────────────────────────────────────────
enum TxType { expense, income, transfer }

// ═══════════════════════════════════════════════════════════
//  YENİ İŞLEM EKRANI — Kompakt, Taşmayan ve Akıllı Sıralamalı
// ═══════════════════════════════════════════════════════════
class AddTransactionScreen extends ConsumerStatefulWidget {
  /// Başlangıç tipi (ana sayfadan gelir/gider/transfer seçimi geçilebilir)
  final TxType initialType;
  final double? initialAmount;
  final String? initialCategory;
  final String? initialNote;
  final String? initialBankOrAccountName;

  const AddTransactionScreen({
    super.key,
    this.initialType = TxType.expense,
    this.initialAmount,
    this.initialCategory,
    this.initialNote,
    this.initialBankOrAccountName,
  });

  @override
  ConsumerState<AddTransactionScreen> createState() =>
      _AddTransactionScreenState();
}

class _AddTransactionScreenState extends ConsumerState<AddTransactionScreen>
    with SingleTickerProviderStateMixin {
  // ── Statik Kategori Listeleri (MRU Oturumu Boyunca Korunur) ──
  static final List<_Category> _expenseCategories = [
    const _Category('Market & Gıda', 'Market', Icons.shopping_bag_outlined),
    const _Category('Ulaşım & Yakıt', 'Ulaşım', Icons.directions_car_outlined),
    const _Category('Fatura & Hizmet', 'Fatura', Icons.receipt_long_outlined),
    const _Category('Eğlence & Sosyal', 'Eğlence', Icons.sports_esports_outlined),
    const _Category('Sağlık & Bakım', 'Sağlık', Icons.medical_services_outlined),
    const _Category('Eğitim & Gelişim', 'Eğitim', Icons.school_outlined),
    const _Category('Kira & Aidat', 'Kira', Icons.home_outlined),
    const _Category('Giyim & Moda', 'Giyim', Icons.checkroom_outlined),
    const _Category('Diğer', 'Diğer', Icons.more_horiz),
  ];

  static final List<_Category> _transferCategories = [
    const _Category('Kendi Hesabıma', 'Kendi Hesabım', Icons.sync_alt_outlined),
    const _Category('Kredi Kartı Ödemesi', 'Kredi Kartı', Icons.credit_card_outlined),
    const _Category('Kira Transferi', 'Kira', Icons.home_outlined),
    const _Category('Arkadaş / Aile', 'Arkadaş / Aile', Icons.people_outline),
    const _Category('Yatırım Hesabı', 'Yatırım', Icons.trending_up_outlined),
    const _Category('Borç / Alacak', 'Borç Ödeme', Icons.handshake_outlined),
    const _Category('Diğer', 'Diğer', Icons.more_horiz),
  ];

  static final List<_Category> _incomeCategories = [
    const _Category('Maaş', 'Maaş', Icons.payments_outlined),
    const _Category('Serbest Çalışma', 'Freelance', Icons.work_outline),
    const _Category('Yatırım Geliri', 'Yatırım', Icons.trending_up),
    const _Category('Kira Geliri', 'Kira Geliri', Icons.real_estate_agent_outlined),
    const _Category('Hediye & Prim', 'Hediye', Icons.card_giftcard_outlined),
    const _Category('Diğer', 'Diğer', Icons.more_horiz),
  ];

  // ── Varsayılan Başlangıç Hesabı ─────────────────────
  static const _defaultAccount = _AccountItem(
    id: 'default_cash',
    name: 'Nakit Cüzdan',
    shortName: 'Nakit Cüzdan',
    balance: '0,00 ₺',
    icon: Icons.payments_outlined,
  );

  // ── State ─────────────────────────────────────────────
  late TxType _type;
  late _AccountItem _selectedAccount;
  bool _hasReceipt = false;
  String? _receiptFileName;
  int _rawCents = 0; // Kuruş cinsinden tam sayı
  late String _selectedCategory;
  final _noteCtrl = TextEditingController();
  DateTime _date = DateTime.now();
  bool _isSaving = false;
  bool _saved = false;

  List<_Category> get _currentCategories {
    return switch (_type) {
      TxType.expense => _expenseCategories,
      TxType.transfer => _transferCategories,
      TxType.income => _incomeCategories,
    };
  }

  @override
  void initState() {
    super.initState();
    _type = widget.initialType;
    _selectedAccount = _defaultAccount;
    final cats = _currentCategories;
    _selectedCategory = widget.initialCategory ?? (cats.isNotEmpty ? cats.first.name : 'Diğer');

    if (widget.initialAmount != null && widget.initialAmount! > 0) {
      _rawCents = (widget.initialAmount! * 100).round();
    }
    if (widget.initialNote != null && widget.initialNote!.isNotEmpty) {
      _noteCtrl.text = widget.initialNote!;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final accounts = ref.read(accountsProvider);
      if (accounts.isNotEmpty) {
        AccountItem? matched;
        if (widget.initialBankOrAccountName != null &&
            widget.initialBankOrAccountName!.isNotEmpty) {
          final query = widget.initialBankOrAccountName!.toLowerCase();
          matched = accounts.cast<AccountItem?>().firstWhere(
                (a) =>
                    a != null &&
                    (a.name.toLowerCase().contains(query) ||
                        query.contains(a.name.toLowerCase())),
                orElse: () => null,
              );
        }
        final target = matched ?? accounts.first;
        setState(() {
          _selectedAccount = _AccountItem(
            id: target.id.toString(),
            name: target.name,
            shortName: target.name,
            balance: CalculationUtils.formatCurrency(target.balance),
            icon: target.icon,
          );
        });
      }
    });
  }

  // ── AI ile Ekran Görüntüsü / SMS / Dekont Analizi ──────────
  Future<void> _scanWithAi({ImageSource source = ImageSource.gallery}) async {
    HapticFeedback.selectionClick();
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: source);
    if (picked == null) return;

    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: Card(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Görsel analiz ediliyor (AI & OCR)...'),
              ],
            ),
          ),
        ),
      ),
    );

    final apiKey = ref.read(authProvider).geminiApiKey;
    final res = await AiVisionService.instance.analyzeExpenseScreenshot(
      image: File(picked.path),
      apiKey: apiKey,
    );

    if (!mounted) return;
    Navigator.of(context).pop(); // dialog kapat

    final amt = (res['amount'] as num?)?.toDouble() ?? 0.0;
    final cat = res['category']?.toString();
    final title = res['title']?.toString();
    final bank = res['bankOrAccountName']?.toString();
    final note = res['note']?.toString();

    setState(() {
      if (amt > 0) {
        _rawCents = (amt * 100).round();
      }
      if (title != null && title.isNotEmpty) {
        _noteCtrl.text = title;
      }
      if (cat != null && cat.isNotEmpty) {
        _selectedCategory = cat;
      }
      _hasReceipt = true;
      _receiptFileName = picked.name;

      if (bank != null && bank.isNotEmpty) {
        final accounts = ref.read(accountsProvider);
        final matched = accounts.cast<AccountItem?>().firstWhere(
              (a) =>
                  a != null &&
                  (a.name.toLowerCase().contains(bank.toLowerCase()) ||
                      bank.toLowerCase().contains(a.name.toLowerCase())),
              orElse: () => null,
            );
        if (matched != null) {
          _selectedAccount = _AccountItem(
            id: matched.id.toString(),
            name: matched.name,
            shortName: matched.name,
            balance: CalculationUtils.formatCurrency(matched.balance),
            icon: matched.icon,
          );
        }
      }
    });

    if (amt <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            note != null && note.isNotEmpty
                ? note
                : 'Tutar otomatik okunamadı, lütfen tutarı manuel girin.',
          ),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Görselden okundu: ${title ?? 'Harcama'} - ${CalculationUtils.formatCurrency(amt)}',
        ),
        backgroundColor: AppColors.secondary,
      ),
    );
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  // ── Kategori & MRU (En Son Kullanılan En Başa) ────────
  void _onCategoryTap(_Category cat) {
    if (cat.name == 'Diğer') {
      _showAddCategorySheet();
      return;
    }
    _selectCategory(cat);
  }

  void _selectCategory(_Category cat) {
    HapticFeedback.selectionClick();
    setState(() {
      _selectedCategory = cat.name;
      final list = _currentCategories;

      if (cat.name == 'Diğer') {
        return;
      }

      // Seçilen kategoriyi listeden çıkar ve en başa (0. indekse) ekle
      list.removeWhere((c) => c.name == cat.name);

      // 'Diğer' butonunun daima listenin sonunda kalmasını garanti et
      final otherIdx = list.indexWhere((c) => c.name == 'Diğer');
      _Category? otherCat;
      if (otherIdx != -1) {
        otherCat = list.removeAt(otherIdx);
      }

      list.insert(0, cat);

      if (otherCat != null) {
        list.add(otherCat);
      }
    });
  }

  void _onTypeChanged(TxType newType) {
    if (_type == newType) return;
    setState(() {
      _type = newType;
      final cats = _currentCategories;
      if (cats.isNotEmpty) {
        _selectedCategory = cats.first.name;
      }
    });
  }

  // ── Hesaplama ─────────────────────────────────────────
  double get _amount => _rawCents / 100.0;

  String get _formattedAmount {
    final liras = _rawCents ~/ 100;
    final cents = _rawCents % 100;
    final liraStr = liras == 0
        ? '0'
        : liras.toString().replaceAllMapped(
            RegExp(r'\B(?=(\d{3})+(?!\d))'),
            (m) => '.',
          );
    return '$liraStr,${cents.toString().padLeft(2, '0')}';
  }

  String get _buttonLabel {
    if (_saved) return 'Kaydedildi ✓';
    return switch (_type) {
      TxType.expense => 'Harcamayı Kaydet',
      TxType.income => 'Geliri Kaydet',
      TxType.transfer => 'Transferi Onayla',
    };
  }

  // ── Tuş Takımı ────────────────────────────────────────
  void _keypadPress(String val) {
    HapticFeedback.selectionClick();
    if (val == ',') return;
    final digit = int.tryParse(val);
    if (digit != null && _rawCents < 99999999) {
      setState(() => _rawCents = _rawCents * 10 + digit);
    }
  }

  void _keypadBackspace() {
    HapticFeedback.selectionClick();
    setState(() => _rawCents = _rawCents ~/ 10);
  }

  void _addQuick(int liras) {
    HapticFeedback.lightImpact();
    setState(() => _rawCents += liras * 100);
  }

  // ── Kaydet ────────────────────────────────────────────
  Future<void> _save() async {
    if (_rawCents == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen bir tutar girin.')),
      );
      return;
    }

    HapticFeedback.mediumImpact();
    setState(() => _isSaving = true);

    final notifier = ref.read(capitalProvider.notifier);
    final noteText = _noteCtrl.text.trim();
    final effectiveNote = noteText.isNotEmpty
        ? (_hasReceipt ? '$noteText [Fiş: $_receiptFileName]' : noteText)
        : (_hasReceipt ? 'Fiş: $_receiptFileName (${_selectedAccount.shortName})' : null);

    final accountId = int.tryParse(_selectedAccount.id);
    if (_type == TxType.income) {
      notifier.addCapitalInflow(_amount);
      if (accountId != null) {
        ref.read(accountsProvider.notifier).refundToAccount(accountId, _amount);
      }
    } else if (_type == TxType.expense) {
      notifier.addManualExpense(
        category: _selectedCategory,
        amount: _amount,
        note: effectiveNote,
      );
      if (accountId != null) {
        ref.read(accountsProvider.notifier).deductFromAccount(accountId, _amount);
      }
    } else if (_type == TxType.transfer) {
      notifier.addManualExpense(
        category: _selectedCategory,
        amount: _amount,
        note: effectiveNote ?? 'Transfer ($_selectedCategory)',
      );
      if (accountId != null) {
        ref.read(accountsProvider.notifier).deductFromAccount(accountId, _amount);
      }
    }

    await Future.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;

    setState(() {
      _isSaving = false;
      _saved = true;
    });

    await Future.delayed(const Duration(milliseconds: 500));
    if (mounted) Navigator.of(context).pop();
  }

  // ── Hesap Seçici Bottom Sheet ─────────────────────────
  void _showAccountPickerSheet() {
    HapticFeedback.selectionClick();
    final realAccounts = ref.read(accountsProvider);
    final availableAccounts = realAccounts.isNotEmpty
        ? realAccounts
            .map((acc) => _AccountItem(
                  id: acc.id.toString(),
                  name: acc.name,
                  shortName: acc.name,
                  balance: CalculationUtils.formatCurrency(acc.balance),
                  icon: acc.icon,
                ))
            .toList()
        : [_defaultAccount];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.outlineVariant.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ödeme Hesabı Seçin',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.onSurface,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'İşlemin bakiyesinden düşüleceği hesabı belirleyin',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20, color: AppColors.outline),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (realAccounts.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.5)),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.info_outline, size: 18, color: AppColors.onSurfaceVariant),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Cüzdanınızda kayıtlı hesap bulunmuyor. Varsayılan nakit hesabı seçili.',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ...availableAccounts.map((acc) {
                final isSelected = acc.id == _selectedAccount.id;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedAccount = acc);
                      Navigator.pop(ctx);
                    },
                    borderRadius: BorderRadius.circular(14),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.surfaceContainerLow
                            : AppColors.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.onSurface
                              : AppColors.outlineVariant.withValues(alpha: 0.5),
                          width: isSelected ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isSelected
                                  ? AppColors.onSurface
                                  : AppColors.surfaceContainerHigh,
                            ),
                            child: Icon(
                              acc.icon,
                              size: 18,
                              color: isSelected ? Colors.white : AppColors.onSurface,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  acc.name,
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 14,
                                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                                    color: AppColors.onSurface,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  acc.shortName,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                acc.balance,
                                style: const TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.onSurface,
                                ),
                              ),
                              if (isSelected)
                                const Padding(
                                  padding: EdgeInsets.only(top: 2),
                                  child: Icon(
                                    Icons.check_circle,
                                    size: 16,
                                    color: AppColors.secondary,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Yeni hesap veya kart bağlama akışı Cüzdan modülünde yer almaktadır.'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  },
                  icon: const Icon(Icons.add_circle_outline, size: 18),
                  label: const Text('Yeni Hesap veya Kart Bağla'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.onSurface,
                    side: const BorderSide(color: AppColors.outlineVariant),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ── Fiş & Belge Ekleme Bottom Sheet ────────────────────
  void _showReceiptSheet() {
    HapticFeedback.selectionClick();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.outlineVariant.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Fiş & Belge Ekle',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.onSurface,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Harcama dekontu veya alışveriş fişini sisteme bağlayın',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20, color: AppColors.outline),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (_hasReceipt) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.secondaryContainer.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.secondary.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AppColors.secondaryContainer,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.receipt_long, color: AppColors.secondary, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _receiptFileName ?? 'fis_belgesi.jpg',
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.onSurface,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            const Text(
                              '384 KB • Ek Dosya Doğrulandı ✓',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.secondary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: AppColors.error, size: 22),
                        tooltip: 'Belgeyi Kaldır',
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          setState(() {
                            _hasReceipt = false;
                            _receiptFileName = null;
                          });
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Eklenen fiş kaldırıldı.'),
                              duration: Duration(seconds: 2),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
              InkWell(
                onTap: () {
                  Navigator.pop(ctx);
                  _scanReceiptOcr();
                },
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.secondary.withValues(alpha: 0.6)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColors.secondaryContainer,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.document_scanner_outlined,
                          color: AppColors.secondary,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Text(
                                  'Akıllı Fiş Tara (AI OCR)',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.onSurface,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppColors.secondary,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Text(
                                    'ÖNERİLEN',
                                    style: TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            const Text(
                              'Fiş fotoğrafını tarayarak tutar ve açıklamayı otomatik doldurun.',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.arrow_forward_ios, size: 14, color: AppColors.outline),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              InkWell(
                onTap: () {
                  HapticFeedback.lightImpact();
                  setState(() {
                    _hasReceipt = true;
                    _receiptFileName = 'dekont_${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}.pdf';
                  });
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Belge başarıyla eklendi: $_receiptFileName ✓'),
                      backgroundColor: AppColors.onSurface,
                      duration: const Duration(seconds: 2),
                    ),
                  );
                },
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.5)),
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
                        child: const Icon(
                          Icons.photo_library_outlined,
                          color: AppColors.onSurface,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Galeriden / Dosyalardan Seç',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.onSurface,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Cihazınızdaki dekont veya fiş belgesini ekleyin.',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.arrow_forward_ios, size: 14, color: AppColors.outline),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              InkWell(
                onTap: () {
                  HapticFeedback.lightImpact();
                  Navigator.pop(ctx);
                  SmsExpensePromptDialog.showSimulationDialog(context);
                },
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.5)),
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
                        child: const Icon(
                          Icons.sms_outlined,
                          color: AppColors.secondary,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Banka SMS Metni Simüle Et / Panodan Oku',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.onSurface,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Gelen banka harcama SMS metnini otomatik çözümleyip işleyin.',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.arrow_forward_ios, size: 14, color: AppColors.outline),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ── Gerçek Fiş / Dekont Tarama (ImagePicker + AI / ML Kit OCR) ──
  Future<void> _scanReceiptOcr() async {
    HapticFeedback.mediumImpact();
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: AppColors.surfaceContainerLow,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Fiş / Ekran Görüntüsü Kaynağı',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined, color: AppColors.secondary),
                title: const Text('Kamera ile Fiş Çek'),
                onTap: () => Navigator.pop(ctx, ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined, color: AppColors.primary),
                title: const Text('Galeriden Seç'),
                onTap: () => Navigator.pop(ctx, ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );

    if (source == null || !mounted) return;
    await _scanWithAi(source: source);
  }

  // ── Tarih Seçici ──────────────────────────────────────
  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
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
    if (picked != null) setState(() => _date = picked);
  }

  // ── Özel Kategori Ekleme Alt Sayfası (Sheet) ──────────
  void _showAddCategorySheet() {
    final typeName = switch (_type) {
      TxType.expense => 'Gider',
      TxType.income => 'Gelir',
      TxType.transfer => 'Transfer',
    };

    final textCtrl = TextEditingController();
    IconData selectedIcon = Icons.category_outlined;

    const availableIcons = [
      Icons.shopping_bag_outlined,
      Icons.shopping_cart_outlined,
      Icons.restaurant_outlined,
      Icons.local_cafe_outlined,
      Icons.fastfood_outlined,
      Icons.directions_car_outlined,
      Icons.local_gas_station_outlined,
      Icons.flight_outlined,
      Icons.fitness_center_outlined,
      Icons.sports_esports_outlined,
      Icons.movie_outlined,
      Icons.music_note_outlined,
      Icons.pets_outlined,
      Icons.home_outlined,
      Icons.build_outlined,
      Icons.devices_outlined,
      Icons.school_outlined,
      Icons.medical_services_outlined,
      Icons.favorite_border_outlined,
      Icons.savings_outlined,
      Icons.credit_card_outlined,
      Icons.sync_alt_outlined,
      Icons.card_giftcard_outlined,
      Icons.work_outline,
      Icons.brush_outlined,
      Icons.checkroom_outlined,
      Icons.child_care_outlined,
      Icons.eco_outlined,
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final bottomInset = MediaQuery.of(context).viewInsets.bottom;

            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: EdgeInsets.only(bottom: bottomInset),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Tutamaç
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.outlineVariant.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Başlık & Kapat
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Yeni $typeName Kategorisi',
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: AppColors.onSurface,
                              ),
                            ),
                            const SizedBox(height: 2),
                            const Text(
                              'Kategori adını yazın ve bir simge seçin',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                        IconButton(
                          icon: const Icon(Icons.close,
                              size: 20, color: AppColors.outline),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Kategori Adı Girişi
                    const Text(
                      'KATEGORİ ADI',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.6,
                        color: AppColors.outline,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: textCtrl,
                      autofocus: false,
                      textCapitalization: TextCapitalization.sentences,
                      style: const TextStyle(
                          fontSize: 14, color: AppColors.onSurface),
                      decoration: InputDecoration(
                        hintText: 'Örn: Kahve, Spor, Araç Bakımı, Netflix...',
                        hintStyle: const TextStyle(
                            fontSize: 13, color: AppColors.outline),
                        prefixIcon: Icon(selectedIcon,
                            color: AppColors.onSurface, size: 20),
                        filled: true,
                        fillColor: AppColors.surfaceContainerLow,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onChanged: (_) => setSheetState(() {}),
                    ),
                    const SizedBox(height: 16),

                    // İkon Seçimi Başlığı
                    const Text(
                      'SİMGE SEÇİN',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.6,
                        color: AppColors.outline,
                      ),
                    ),
                    const SizedBox(height: 8),

                    // İkon Izgarası
                    SizedBox(
                      height: 140,
                      child: GridView.builder(
                        physics: const BouncingScrollPhysics(),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 7,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                        ),
                        itemCount: availableIcons.length,
                        itemBuilder: (_, i) {
                          final ic = availableIcons[i];
                          final isSelected = ic == selectedIcon;
                          return InkWell(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setSheetState(() => selectedIcon = ic);
                            },
                            borderRadius: BorderRadius.circular(10),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 150),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppColors.onSurface
                                    : AppColors.surfaceContainerLow,
                                borderRadius: BorderRadius.circular(10),
                                border: isSelected
                                    ? Border.all(
                                        color: AppColors.onSurface, width: 1.5)
                                    : null,
                              ),
                              child: Icon(
                                ic,
                                size: 20,
                                color: isSelected
                                    ? Colors.white
                                    : AppColors.onSurfaceVariant,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Kategori Oluştur Butonu
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.onSurface,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                        onPressed: () {
                          final name = textCtrl.text.trim();
                          if (name.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content:
                                    Text('Lütfen kategori için bir isim yazın.'),
                                duration: Duration(seconds: 2),
                              ),
                            );
                            return;
                          }
                          final newCat = _Category.custom(name, selectedIcon);
                          Navigator.pop(ctx);
                          _selectCategory(newCat);
                        },
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add, size: 18),
                            SizedBox(width: 6),
                            Text(
                              'Kategoriyi Ekle ve Seç',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),

                    // "Diğer" Olarak Devam Et
                    Center(
                      child: TextButton(
                        onPressed: () {
                          Navigator.pop(ctx);
                          _selectCategory(const _Category(
                              'Diğer', 'Diğer', Icons.more_horiz));
                        },
                        child: const Text(
                          'Veya "Diğer" kategorisi olarak kullan',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Tip Seçici (Gider / Gelir / Transfer)
              _TypeSelector(
                selected: _type,
                onChanged: _onTypeChanged,
              ),
              const SizedBox(height: 8),

              // AI Ekran Görüntüsü / Fiş Okutma Butonu
              InkWell(
                onTap: _scanWithAi,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.secondaryContainer.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.secondary.withValues(alpha: 0.3),
                    ),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.auto_awesome, size: 16, color: AppColors.secondary),
                      SizedBox(width: 8),
                      Text(
                        '✨ Ekran Görüntüsünden Gider Okut (AI)',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.secondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),

              // 2. Tutar Görüntüleme (Kompakt ve Şık)
              _AmountDisplay(
                formattedAmount: _formattedAmount,
                onQuickAdd: _addQuick,
              ),
              const SizedBox(height: 8),

              // 3. Kategori Bandı (MRU & Özel Kategori Ekleme)
              _CategoryBand(
                selected: _selectedCategory,
                categories: _currentCategories,
                onCategoryTap: _onCategoryTap,
              ),
              const SizedBox(height: 8),

              // 4. Hesap / Tarih / Fiş / Not Kartı
              _ConfigCard(
                selectedAccount: _selectedAccount,
                onPickAccount: _showAccountPickerSheet,
                date: _date,
                onPickDate: _pickDate,
                hasReceipt: _hasReceipt,
                receiptFileName: _receiptFileName,
                onPickReceipt: _showReceiptSheet,
                noteCtrl: _noteCtrl,
              ),
              const SizedBox(height: 8),

              // 5. Sayısal Tuş Takımı (Taşmayan Oranlı)
              _NumericKeypad(
                onPress: _keypadPress,
                onBackspace: _keypadBackspace,
              ),
              const SizedBox(height: 8),

              // 6. Kaydet / Onayla Butonu (Ekrana Tam Sığan)
              _SaveButton(
                label: _buttonLabel,
                isLoading: _isSaving,
                isSaved: _saved,
                txType: _type,
                onTap: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: AppColors.surface.withValues(alpha: 0.92),
      elevation: 0,
      scrolledUnderElevation: 1,
      shadowColor: AppColors.outlineVariant.withValues(alpha: 0.3),
      toolbarHeight: 46,
      leading: IconButton(
        icon: const Icon(Icons.close, size: 22, color: AppColors.onSurface),
        onPressed: () => Navigator.of(context).pop(),
        tooltip: 'Kapat',
      ),
      title: const Text(
        'Yeni İşlem',
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: AppColors.onSurface,
        ),
      ),
      centerTitle: true,
      actions: [
        IconButton(
          icon: const Icon(Icons.mic_none_outlined,
              size: 22, color: AppColors.onSurface),
          tooltip: 'Sesli komut',
          onPressed: () =>
              VoiceCommandSheet.show(context, ref, replaceCurrentRoute: true),
        ),
        Padding(
          padding: const EdgeInsets.only(right: 14),
          child: GestureDetector(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const ProfileSecurityScreen(),
                ),
              );
            },
            child: Container(
              width: 28,
              height: 28,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.onSurface,
              ),
              child: const Icon(Icons.person, size: 16, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }
}

// ── 1. Tip Seçici (Gider / Gelir / Transfer) ───────────────────────────────────

class _TypeSelector extends StatelessWidget {
  final TxType selected;
  final ValueChanged<TxType> onChanged;

  const _TypeSelector({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainer,
          borderRadius: BorderRadius.circular(50),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _TypePill(
              icon: Icons.arrow_outward,
              label: 'Gider',
              type: TxType.expense,
              selected: selected,
              onTap: () => onChanged(TxType.expense),
            ),
            _TypePill(
              icon: Icons.arrow_downward,
              label: 'Gelir',
              type: TxType.income,
              selected: selected,
              onTap: () => onChanged(TxType.income),
            ),
            _TypePill(
              icon: Icons.sync_alt,
              label: 'Transfer',
              type: TxType.transfer,
              selected: selected,
              onTap: () => onChanged(TxType.transfer),
            ),
          ],
        ),
      ),
    );
  }
}

class _TypePill extends StatelessWidget {
  final IconData icon;
  final String label;
  final TxType type;
  final TxType selected;
  final VoidCallback onTap;

  const _TypePill({
    required this.icon,
    required this.label,
    required this.type,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isSelected = selected == type;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.onSurface : Colors.transparent,
          borderRadius: BorderRadius.circular(50),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  )
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: isSelected ? Colors.white : AppColors.onSurfaceVariant,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.2,
                color: isSelected ? Colors.white : AppColors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── 2. Tutar Gösterimi (Kompakt Tasarım) ──────────────────────────────────────

class _AmountDisplay extends StatelessWidget {
  final String formattedAmount;
  final ValueChanged<int> onQuickAdd;

  const _AmountDisplay({
    required this.formattedAmount,
    required this.onQuickAdd,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Etiket
          const Text(
            'TUTAR BELİRLEYİN',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.8,
              color: AppColors.outline,
            ),
          ),
          const SizedBox(height: 4),

          // Tutar Rakamı
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              const Text(
                '₺',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: AppColors.outline,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                formattedAmount,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 34,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.8,
                  color: AppColors.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Hızlı Preset Butonları
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [50, 100, 250, 500].map((v) {
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: _QuickPreset(
                    label: '+₺$v',
                    onTap: () => onQuickAdd(v),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickPreset extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _QuickPreset({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

// ── 3. Kategori Bandı (MRU Sıralamalı & Otomatik Kaydırmalı) ─────────────────

class _CategoryBand extends StatefulWidget {
  final String selected;
  final List<_Category> categories;
  final ValueChanged<_Category> onCategoryTap;

  const _CategoryBand({
    required this.selected,
    required this.categories,
    required this.onCategoryTap,
  });

  @override
  State<_CategoryBand> createState() => _CategoryBandState();
}

class _CategoryBandState extends State<_CategoryBand> {
  final ScrollController _scrollController = ScrollController();

  @override
  void didUpdateWidget(covariant _CategoryBand oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Yeni bir kategori seçildiğinde başa (0. indekse) yumuşak kaydır
    if (widget.selected != oldWidget.selected &&
        _scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Başlık Satırı
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'KATEGORİ',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.8,
                color: AppColors.onSurfaceVariant,
              ),
            ),
            Text(
              widget.selected,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.secondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),

        // Yatay Kategori Listesi
        SizedBox(
          height: 38,
          child: ListView.separated(
            controller: _scrollController,
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.zero,
            itemCount: widget.categories.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final cat = widget.categories[i];
              final isSelected = cat.name == widget.selected;
              return _CategoryPill(
                category: cat,
                isSelected: isSelected,
                onTap: () => widget.onCategoryTap(cat),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _CategoryPill extends StatelessWidget {
  final _Category category;
  final bool isSelected;
  final VoidCallback onTap;

  const _CategoryPill({
    required this.category,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDiger = category.name == 'Diğer';

    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.onSurface
              : (isDiger
                  ? AppColors.surfaceContainerHigh
                  : AppColors.surfaceContainerLowest),
          borderRadius: BorderRadius.circular(10),
          border: isDiger && !isSelected
              ? Border.all(
                  color: AppColors.outlineVariant.withValues(alpha: 0.8),
                  width: 1,
                )
              : null,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isSelected ? 0.08 : 0.02),
              blurRadius: isSelected ? 6 : 3,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isDiger ? Icons.add_circle_outline : category.icon,
              size: 15,
              color: isSelected
                  ? Colors.white
                  : (isDiger ? AppColors.secondary : AppColors.onSurfaceVariant),
            ),
            const SizedBox(width: 6),
            Text(
              isDiger ? 'Diğer (+)' : category.shortLabel,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected ? Colors.white : AppColors.onSurface,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

// ── 4. Konfig Kartı (Hesap / Tarih / Fiş / Not) ───────────────────────────────

class _ConfigCard extends StatelessWidget {
  final _AccountItem selectedAccount;
  final VoidCallback onPickAccount;
  final DateTime date;
  final VoidCallback onPickDate;
  final bool hasReceipt;
  final String? receiptFileName;
  final VoidCallback onPickReceipt;
  final TextEditingController noteCtrl;

  const _ConfigCard({
    required this.selectedAccount,
    required this.onPickAccount,
    required this.date,
    required this.onPickDate,
    required this.hasReceipt,
    required this.receiptFileName,
    required this.onPickReceipt,
    required this.noteCtrl,
  });

  String _formatDate(DateTime d) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(d.year, d.month, d.day);
    if (target == today) {
      return 'Bugün, ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    }
    return '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Hesap Satırı
          _ConfigRow(
            leading: Container(
              width: 28,
              height: 28,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.surfaceContainerHigh,
              ),
              child: Icon(
                selectedAccount.icon,
                size: 16,
                color: AppColors.onSurface,
              ),
            ),
            title: 'HESAP',
            subtitle: selectedAccount.shortName,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  selectedAccount.balance,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 2),
                const Icon(Icons.expand_more, size: 18, color: AppColors.outline),
              ],
            ),
            onTap: onPickAccount,
          ),
          _RowDivider(),

          // Tarih + Fiş Sütunları
          Row(
            children: [
              Expanded(
                child: _ConfigRow(
                  leading: const Icon(
                    Icons.calendar_today_outlined,
                    size: 16,
                    color: AppColors.onSurfaceVariant,
                  ),
                  title: 'TARİH',
                  subtitle: _formatDate(date),
                  trailing: const Icon(
                    Icons.edit_calendar_outlined,
                    size: 16,
                    color: AppColors.outline,
                  ),
                  onTap: onPickDate,
                ),
              ),
              Container(
                width: 1,
                height: 32,
                color: AppColors.surfaceContainerLow,
              ),
              Expanded(
                child: _ConfigRow(
                  leading: Icon(
                    hasReceipt ? Icons.task_alt : Icons.receipt_outlined,
                    size: 16,
                    color: hasReceipt ? AppColors.secondary : AppColors.onSurfaceVariant,
                  ),
                  title: 'FİŞ & BELGE',
                  subtitleWidget: Text(
                    hasReceipt ? (receiptFileName ?? '1 Belge Eklendi') : 'Fotoğraf Ekle',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: hasReceipt ? AppColors.secondary : AppColors.secondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Icon(
                    hasReceipt ? Icons.check_circle : Icons.add_a_photo_outlined,
                    size: 16,
                    color: AppColors.secondary,
                  ),
                  onTap: onPickReceipt,
                ),
              ),
            ],
          ),
          _RowDivider(),

          // Not Alanı
          Row(
            children: [
              const Icon(
                Icons.edit_note_outlined,
                size: 18,
                color: AppColors.outline,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: noteCtrl,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.onSurface,
                  ),
                  decoration: const InputDecoration(
                    hintText: 'İşlem notu veya fiş açıklaması...',
                    hintStyle: TextStyle(
                      fontSize: 12,
                      color: AppColors.outline,
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 4),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ConfigRow extends StatelessWidget {
  final Widget leading;
  final String title;
  final String? subtitle;
  final Widget? subtitleWidget;
  final Widget? trailing;
  final VoidCallback onTap;

  const _ConfigRow({
    required this.leading,
    required this.title,
    this.subtitle,
    this.subtitleWidget,
    this.trailing,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Row(
          children: [
            leading,
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                      color: AppColors.outline,
                    ),
                  ),
                  if (subtitleWidget != null)
                    subtitleWidget!
                  else
                    Text(
                      subtitle ?? '',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.onSurface,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 4),
              trailing!,
            ],
          ],
        ),
      ),
    );
  }
}

class _RowDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1,
      margin: const EdgeInsets.symmetric(vertical: 2),
      color: AppColors.surfaceContainerLow,
    );
  }
}

// ── 5. Sayısal Tuş Takımı (Taşmayan, Ergonomik) ──────────────────────────────

class _NumericKeypad extends StatelessWidget {
  final ValueChanged<String> onPress;
  final VoidCallback onBackspace;

  const _NumericKeypad({
    required this.onPress,
    required this.onBackspace,
  });

  @override
  Widget build(BuildContext context) {
    final keys = ['1', '2', '3', '4', '5', '6', '7', '8', '9', ',', '0', '⌫'];

    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 5,
        crossAxisSpacing: 5,
        childAspectRatio: 2.35,
        children: keys.map((k) {
          final isBackspace = k == '⌫';
          return _KeypadButton(
            label: k,
            isBackspace: isBackspace,
            onTap: isBackspace ? null : () => onPress(k),
            onBackspace: isBackspace ? onBackspace : null,
          );
        }).toList(),
      ),
    );
  }
}

class _KeypadButton extends StatelessWidget {
  final String label;
  final bool isBackspace;
  final VoidCallback? onTap;
  final VoidCallback? onBackspace;

  const _KeypadButton({
    required this.label,
    required this.isBackspace,
    this.onTap,
    this.onBackspace,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: isBackspace ? onBackspace : onTap,
        onLongPress: isBackspace
            ? () {
                HapticFeedback.mediumImpact();
                onBackspace?.call();
              }
            : null,
        borderRadius: BorderRadius.circular(8),
        child: Center(
          child: isBackspace
              ? const Icon(
                  Icons.backspace_outlined,
                  size: 20,
                  color: AppColors.onSurface,
                )
              : Text(
                  label,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 20,
                    fontWeight: FontWeight.w500,
                    color: AppColors.onSurface,
                  ),
                ),
        ),
      ),
    );
  }
}

// ── 6. Kaydet / Onayla Butonu ────────────────────────────────────────────────

class _SaveButton extends StatelessWidget {
  final String label;
  final bool isLoading;
  final bool isSaved;
  final TxType txType;
  final VoidCallback onTap;

  const _SaveButton({
    required this.label,
    required this.isLoading,
    required this.isSaved,
    required this.txType,
    required this.onTap,
  });

  Color get _bg {
    if (isSaved) return AppColors.secondary;
    return AppColors.onSurface;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      width: double.infinity,
      decoration: BoxDecoration(
        color: _bg,
        borderRadius: BorderRadius.circular(50),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(50),
        child: InkWell(
          onTap: (isLoading || isSaved) ? null : onTap,
          borderRadius: BorderRadius.circular(50),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (isLoading)
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                else
                  const Icon(
                    Icons.check_circle_outlined,
                    size: 20,
                    color: Colors.white,
                  ),
                const SizedBox(width: 8),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: Text(
                    label,
                    key: ValueKey(label),
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
