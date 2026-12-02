import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/theme_colors.dart';
import '../../../core/utils/calculation_utils.dart';
import '../../../services/ai_vision_service.dart';
import '../../../widgets/voice_command_sheet.dart';
import '../../auth/providers/auth_provider.dart';
import '../../dashboard/providers/capital_provider.dart';
import '../../settings/presentation/profile_security_screen.dart';
import '../providers/account_provider.dart';
import 'widgets/add_tx_account_section.dart';
import 'widgets/add_tx_ai_banner.dart';
import 'widgets/add_tx_amount_card.dart';
import 'widgets/add_tx_category_section.dart';
import 'widgets/add_tx_models.dart';
import 'widgets/add_tx_numpad.dart';
import 'widgets/add_tx_receipt_sheet.dart';
import 'widgets/add_tx_type_selector.dart';

export 'widgets/add_tx_models.dart' show TxType;

/// Yeni işlem ekleme ekranı — kompakt, taşmayan ve akıllı önerili tasarım.
class AddTransactionScreen extends ConsumerStatefulWidget {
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

class _AddTransactionScreenState extends ConsumerState<AddTransactionScreen> {
  static final List<AddTxCategory> _expenseCategories =
      buildDefaultExpenseCategories();
  static final List<AddTxCategory> _transferCategories =
      buildDefaultTransferCategories();
  static final List<AddTxCategory> _incomeCategories =
      buildDefaultIncomeCategories();

  late TxType _type;
  late AddTxAccountItem _selectedAccount;
  bool _hasReceipt = false;
  String? _receiptFileName;
  int _rawCents = 0;
  int _quickAddTick = 0;
  late String _selectedCategory;
  bool _userManuallySelectedCategory = false;
  bool _isAutoSuggestedCategory = false;
  bool _isProgrammaticNoteChange = false;
  final _noteCtrl = TextEditingController();
  DateTime _date = DateTime.now();
  bool _isSaving = false;
  bool _saved = false;

  List<AddTxCategory> get _currentCategories {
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
    _selectedAccount = kDefaultAddTxAccount;
    final cats = _currentCategories;
    _selectedCategory =
        widget.initialCategory ?? (cats.isNotEmpty ? cats.first.name : 'Diğer');

    if (widget.initialAmount != null && widget.initialAmount! > 0) {
      _rawCents = (widget.initialAmount! * 100).round();
    }
    if (widget.initialNote != null && widget.initialNote!.isNotEmpty) {
      _noteCtrl.text = widget.initialNote!;
    }
    _noteCtrl.addListener(_onNoteChanged);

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
          _selectedAccount = AddTxAccountItem(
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

  @override
  void dispose() {
    _noteCtrl.removeListener(_onNoteChanged);
    _noteCtrl.dispose();
    super.dispose();
  }

  void _onNoteChanged() {
    if (_isProgrammaticNoteChange || _userManuallySelectedCategory) return;

    final suggested = suggestCategoryForNote(_noteCtrl.text, _currentCategories);
    if (suggested != null) {
      if (_selectedCategory != suggested.name || !_isAutoSuggestedCategory) {
        _selectCategory(suggested, isManual: false);
      }
    } else if (_isAutoSuggestedCategory) {
      setState(() => _isAutoSuggestedCategory = false);
    }
  }

  Future<void> _scanWithAi({ImageSource source = ImageSource.gallery}) async {
    HapticFeedback.selectionClick();
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: source);
    if (picked == null || !mounted) return;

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
    Navigator.of(context).pop();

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
        _isProgrammaticNoteChange = true;
        _noteCtrl.text = title;
        _isProgrammaticNoteChange = false;
      }
      if (cat != null && cat.isNotEmpty) {
        _selectedCategory = cat;
        _isAutoSuggestedCategory = false;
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
          _selectedAccount = AddTxAccountItem(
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

  Future<void> _scanReceiptOcr() async {
    final source = await showAddTxReceiptSourceSheet(context);
    if (source == null || !mounted) return;
    await _scanWithAi(source: source);
  }

  void _onCategoryTap(AddTxCategory cat) {
    if (cat.name == 'Diğer') {
      showAddTxCategorySheet(
        context: context,
        txType: _type,
        onCategoryCreated: (newCat) => _selectCategory(newCat, isManual: true),
      );
      return;
    }
    _selectCategory(cat, isManual: true);
  }

  void _selectCategory(AddTxCategory cat, {required bool isManual}) {
    if (isManual) {
      HapticFeedback.selectionClick();
    }
    setState(() {
      _selectedCategory = cat.name;
      if (isManual) {
        _userManuallySelectedCategory = true;
        _isAutoSuggestedCategory = false;
      } else {
        _isAutoSuggestedCategory = true;
      }

      final list = _currentCategories;
      if (cat.name == 'Diğer') return;

      list.removeWhere((c) => c.name == cat.name);
      final otherIdx = list.indexWhere((c) => c.name == 'Diğer');
      AddTxCategory? otherCat;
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
      _userManuallySelectedCategory = false;
      _isAutoSuggestedCategory = false;
      final cats = _currentCategories;
      if (cats.isNotEmpty) {
        _selectedCategory = cats.first.name;
      }
    });
    if (_noteCtrl.text.trim().isNotEmpty) {
      _onNoteChanged();
    }
  }

  double get _amount => _rawCents / 100.0;

  String get _buttonLabel {
    if (_saved) return 'Kaydedildi ✓';
    return switch (_type) {
      TxType.expense => 'Harcamayı Kaydet',
      TxType.income => 'Geliri Kaydet',
      TxType.transfer => 'Transferi Onayla',
    };
  }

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
    setState(() {
      _rawCents = (_rawCents + liras * 100).clamp(0, 99999999);
      _quickAddTick++;
    });
  }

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
        : (_hasReceipt
            ? 'Fiş: $_receiptFileName (${_selectedAccount.shortName})'
            : null);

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

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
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
    if (picked != null) setState(() => _date = picked);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.bgColor,
      appBar: _buildAppBar(),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AddTxTypeSelector(
                selected: _type,
                onChanged: _onTypeChanged,
              ),
              const SizedBox(height: 8),
              AddTxAiBanner(
                onScanTap: _scanWithAi,
                onVoiceTap: () =>
                    VoiceCommandSheet.show(context, ref, replaceCurrentRoute: true),
              ),
              const SizedBox(height: 8),
              AddTxAmountCard(
                rawCents: _rawCents,
                quickAddTick: _quickAddTick,
                onQuickAdd: _addQuick,
              ),
              const SizedBox(height: 8),
              AddTxCategorySection(
                selected: _selectedCategory,
                isAutoSuggested: _isAutoSuggestedCategory,
                categories: _currentCategories,
                onCategoryTap: _onCategoryTap,
              ),
              const SizedBox(height: 8),
              AddTxConfigCard(
                selectedAccount: _selectedAccount,
                onPickAccount: () => showAddTxAccountPickerSheet(
                  context: context,
                  realAccounts: ref.read(accountsProvider),
                  selectedAccount: _selectedAccount,
                  onAccountSelected: (acc) =>
                      setState(() => _selectedAccount = acc),
                ),
                date: _date,
                onPickDate: _pickDate,
                hasReceipt: _hasReceipt,
                receiptFileName: _receiptFileName,
                onPickReceipt: () => showAddTxReceiptSheet(
                  context: context,
                  hasReceipt: _hasReceipt,
                  receiptFileName: _receiptFileName,
                  onRemoveReceipt: () => setState(() {
                    _hasReceipt = false;
                    _receiptFileName = null;
                  }),
                  onScanReceiptOcr: _scanReceiptOcr,
                  onAttachMockReceipt: (fileName) => setState(() {
                    _hasReceipt = true;
                    _receiptFileName = fileName;
                  }),
                ),
                noteCtrl: _noteCtrl,
              ),
              const SizedBox(height: 8),
              AddTxNumericKeypad(
                onPress: _keypadPress,
                onBackspace: _keypadBackspace,
              ),
              const SizedBox(height: 8),
              AddTxSaveButton(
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
      backgroundColor: context.bgColor.withValues(alpha: 0.92),
      elevation: 0,
      scrolledUnderElevation: 1,
      shadowColor: context.borderSubtle.withValues(alpha: 0.3),
      toolbarHeight: 46,
      leading: IconButton(
        icon: Icon(Icons.close, size: 22, color: context.textPrimary),
        onPressed: () => Navigator.of(context).pop(),
        tooltip: 'Kapat',
      ),
      title: Text(
        'Yeni İşlem',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: context.textPrimary,
        ),
      ),
      centerTitle: true,
      actions: [
        IconButton(
          icon: Icon(
            Icons.mic_none_outlined,
            size: 22,
            color: context.textPrimary,
          ),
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
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: context.primaryButtonBg,
              ),
              child: Icon(
                Icons.person,
                size: 16,
                color: context.primaryButtonFg,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
