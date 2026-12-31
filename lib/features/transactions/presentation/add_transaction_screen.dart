import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/theme_colors.dart';
import '../../../core/utils/app_toast.dart';
import '../../../core/utils/calculation_utils.dart';
import '../../../core/utils/sound_service.dart';
import '../../../services/ai_vision_service.dart';
import '../../../services/voice_expense_service.dart';
import '../../../widgets/voice_command_sheet.dart';
import '../../auth/providers/auth_provider.dart';
import '../../dashboard/providers/capital_provider.dart';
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
  final String? initialTargetBankOrAccountName;

  const AddTransactionScreen({
    super.key,
    this.initialType = TxType.expense,
    this.initialAmount,
    this.initialCategory,
    this.initialNote,
    this.initialBankOrAccountName,
    this.initialTargetBankOrAccountName,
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
  AddTxAccountItem? _targetAccount;
  bool _hasReceipt = false;
  String? _receiptFileName;
  String _amountInput = '';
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

  static AddTxAccountItem _toAddTxAccount(AccountItem acc) {
    return AddTxAccountItem(
      id: acc.id.toString(),
      name: acc.name,
      shortName: acc.name,
      balance: CalculationUtils.formatCurrency(acc.balance),
      icon: acc.icon,
    );
  }

  static String _formatDoubleToInput(double value) {
    if (value <= 0) return '';
    final roundedCents = (value * 100).round();
    if (roundedCents % 100 == 0) {
      return (roundedCents ~/ 100).toString();
    }
    final formatted = (roundedCents / 100.0).toStringAsFixed(2);
    final trimmed = formatted.replaceFirst(RegExp(r'0+$'), '');
    return trimmed.replaceAll('.', ',');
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
      _amountInput = _formatDoubleToInput(widget.initialAmount!);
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
          final matchedName = VoiceExpenseService.matchKnownAccount(
            widget.initialBankOrAccountName!,
            accounts.map((a) => a.name),
          );
          if (matchedName != null) {
            matched = accounts.cast<AccountItem?>().firstWhere(
                  (a) => a?.name == matchedName,
                  orElse: () => null,
                );
          }
        }
        final source = matched ?? accounts.first;

        AccountItem? matchedTarget;
        if (widget.initialTargetBankOrAccountName != null &&
            widget.initialTargetBankOrAccountName!.isNotEmpty) {
          final matchedTargetName = VoiceExpenseService.matchKnownAccount(
            widget.initialTargetBankOrAccountName!,
            accounts.map((a) => a.name),
          );
          if (matchedTargetName != null) {
            matchedTarget = accounts.cast<AccountItem?>().firstWhere(
                  (a) => a?.name == matchedTargetName,
                  orElse: () => null,
                );
          }
        }
        matchedTarget ??= accounts.cast<AccountItem?>().firstWhere(
              (a) => a != null && a.id != source.id,
              orElse: () => null,
            );

        setState(() {
          _selectedAccount = _toAddTxAccount(source);
          if (matchedTarget != null) {
            _targetAccount = _toAddTxAccount(matchedTarget);
          }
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
        _amountInput = _formatDoubleToInput(amt);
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
        final matchedName = VoiceExpenseService.matchKnownAccount(
          bank,
          accounts.map((a) => a.name),
        );
        final matched = matchedName == null
            ? null
            : accounts.cast<AccountItem?>().firstWhere(
                  (a) => a?.name == matchedName,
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
      AppToast.showError(
        context,
        note != null && note.isNotEmpty
            ? note
            : 'Tutar otomatik okunamadı, lütfen tutarı manuel girin.',
      );
      return;
    }

    AppToast.showSuccess(
      context,
      'Görselden okundu: ${title ?? 'Harcama'} - ${CalculationUtils.formatCurrency(amt)}',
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
      AppSoundService.instance.play(UiSound.tap);
    }
    setState(() {
      _selectedCategory = cat.name;
      if (isManual) {
        _userManuallySelectedCategory = true;
        _isAutoSuggestedCategory = false;
      } else {
        _isAutoSuggestedCategory = true;
      }
      // Özel olarak yeni oluşturulan kategori listede yoksa ekle, ancak mevcut sırayı zıplatma
      if (cat.name != 'Diğer' &&
          !_currentCategories.any((c) => c.name == cat.name)) {
        final otherIdx =
            _currentCategories.indexWhere((c) => c.name == 'Diğer');
        if (otherIdx != -1) {
          _currentCategories.insert(otherIdx, cat);
        } else {
          _currentCategories.add(cat);
        }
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

  double get _amount => AddTxAmountCard.parseInput(_amountInput);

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
    AppSoundService.instance.play(UiSound.tap);
    if (val == ',') {
      if (_amountInput.contains(',')) return;
      setState(() {
        _amountInput = _amountInput.isEmpty ? '0,' : '$_amountInput,';
      });
      return;
    }
    if (!RegExp(r'^[0-9]$').hasMatch(val)) return;

    setState(() {
      if (_amountInput.contains(',')) {
        final parts = _amountInput.split(',');
        final frac = parts.length > 1 ? parts[1] : '';
        if (frac.length < 2) {
          _amountInput = '$_amountInput$val';
        }
        return;
      }
      if (_amountInput.isEmpty || _amountInput == '0') {
        _amountInput = val == '0' ? '' : val;
        return;
      }
      if (_amountInput.length < 9) {
        _amountInput = '$_amountInput$val';
      }
    });
  }

  void _keypadBackspace() {
    if (_amountInput.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() {
      _amountInput = _amountInput.substring(0, _amountInput.length - 1);
      if (_amountInput == '0') {
        _amountInput = '';
      }
    });
  }

  void _addQuick(int liras) {
    AppSoundService.instance.play(UiSound.tap);
    setState(() {
      final next = (_amount + liras).clamp(0.0, 999999999.0);
      _amountInput = _formatDoubleToInput(next);
      _quickAddTick++;
    });
  }

  Future<void> _save() async {
    if (_amount <= 0) {
      AppToast.showWarning(context, 'Lütfen bir tutar girin.');
      return;
    }

    final accountId = int.tryParse(_selectedAccount.id);
    final targetId =
        _targetAccount != null ? int.tryParse(_targetAccount!.id) : null;

    if (_type == TxType.transfer &&
        _targetAccount != null &&
        _targetAccount!.id == _selectedAccount.id) {
      AppToast.showWarning(context, 'Kaynak ve hedef hesap farklı olmalıdır.');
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

    if (_type == TxType.income) {
      notifier.addCapitalInflow(_amount);
      if (accountId != null) {
        ref.read(accountsProvider.notifier).refundToAccount(accountId, _amount);
      }
      AppSoundService.instance.play(UiSound.income);
    } else if (_type == TxType.expense) {
      notifier.addManualExpense(
        category: _selectedCategory,
        amount: _amount,
        note: effectiveNote,
      );
      if (accountId != null) {
        ref.read(accountsProvider.notifier).deductFromAccount(accountId, _amount);
      }
      AppSoundService.instance.play(UiSound.expense);
    } else if (_type == TxType.transfer) {
      if (accountId != null && targetId != null && targetId != accountId) {
        await ref
            .read(accountsProvider.notifier)
            .deductFromAccount(accountId, _amount);
        await ref
            .read(accountsProvider.notifier)
            .refundToAccount(targetId, _amount);
      } else {
        notifier.addManualExpense(
          category: _selectedCategory,
          amount: _amount,
          note: effectiveNote ?? 'Transfer ($_selectedCategory)',
        );
        if (accountId != null) {
          ref
              .read(accountsProvider.notifier)
              .deductFromAccount(accountId, _amount);
        }
      }
      AppSoundService.instance.play(UiSound.transfer);
    }

    await Future.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;

    setState(() {
      _isSaving = false;
      _saved = true;
    });

    if (_type == TxType.transfer &&
        _targetAccount != null &&
        targetId != accountId) {
      AppToast.showSuccess(
        context,
        '${_selectedAccount.shortName} → ${_targetAccount!.shortName} transferi tamamlandı.',
      );
    }

    await Future.delayed(const Duration(milliseconds: 450));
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
                rawInput: _amountInput,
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
                isTransfer: _type == TxType.transfer,
                targetAccount: _targetAccount,
                onPickTargetAccount: () => showAddTxAccountPickerSheet(
                  context: context,
                  realAccounts: ref.read(accountsProvider),
                  selectedAccount: _targetAccount ?? _selectedAccount,
                  onAccountSelected: (acc) =>
                      setState(() => _targetAccount = acc),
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
    );
  }
}
