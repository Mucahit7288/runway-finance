import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme_colors.dart';
import '../../../core/utils/app_toast.dart';
import '../../../core/widgets/leita_design_system.dart';
import '../../../main.dart' show currentTabProvider, walletInitialSubTabProvider;
import '../../../services/report_export_service.dart';
import '../../auth/providers/auth_provider.dart';
import '../../dashboard/providers/capital_provider.dart';
import '../providers/account_provider.dart';
import 'widgets/account_detail_sections.dart';
import 'widgets/account_detail_sheets.dart';

// ═══════════════════════════════════════════════════════════
//  Hesap Veri Modeli
// ═══════════════════════════════════════════════════════════
class AccountInfo {
  final int? accountId;
  final String bankName;
  final String accountType;
  final String iban;
  final String branch;
  final String accountNo;
  final double balance;
  final IconData icon;
  final bool isActive;
  final List<AccountTransaction> recentTransactions;

  const AccountInfo({
    this.accountId,
    required this.bankName,
    required this.accountType,
    required this.iban,
    this.branch = '',
    this.accountNo = '',
    required this.balance,
    required this.icon,
    this.isActive = true,
    this.recentTransactions = const [],
  });
}

class AccountTransaction {
  final String merchant;
  final String subtitle;
  final double amount;
  final bool isIncome;
  final IconData icon;
  final String paymentMethod;

  const AccountTransaction({
    required this.merchant,
    required this.subtitle,
    required this.amount,
    required this.isIncome,
    required this.icon,
    required this.paymentMethod,
  });
}

// ═══════════════════════════════════════════════════════════
//  HESAP DETAY VE BAKİYE DÜZENLEME EKRANI
// ═══════════════════════════════════════════════════════════
class AccountDetailScreen extends ConsumerStatefulWidget {
  final AccountInfo account;

  const AccountDetailScreen({super.key, required this.account});

  @override
  ConsumerState<AccountDetailScreen> createState() =>
      _AccountDetailScreenState();
}

class _AccountDetailScreenState extends ConsumerState<AccountDetailScreen> {
  late double _currentBalance;
  late final TextEditingController _balanceController;
  late final ScrollController _scrollController;
  final GlobalKey _adjustmentSectionKey = GlobalKey();
  String _selectedReason = 'Manuel Düzeltme';
  bool _autoLedger = true;

  @override
  void initState() {
    super.initState();
    _currentBalance = widget.account.balance;
    _balanceController = TextEditingController(
      text: _formatInput(_currentBalance),
    );
    _scrollController = ScrollController();
  }

  @override
  void dispose() {
    _balanceController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  String _formatInput(double val) {
    return val.toStringAsFixed(2).replaceAll('.', ',');
  }

  double _parsedBalance() {
    final raw = _balanceController.text
        .replaceAll('.', '')
        .replaceAll(',', '.');
    return double.tryParse(raw) ?? _currentBalance;
  }

  double get _diff => _parsedBalance() - widget.account.balance;

  void _adjustAmount(double delta) {
    HapticFeedback.selectionClick();
    double val = _parsedBalance() + delta;
    if (val < 0) val = 0;
    setState(() {
      _balanceController.text = _formatInput(val);
      _balanceController.selection = TextSelection.fromPosition(
        TextPosition(offset: _balanceController.text.length),
      );
    });
  }

  void _scrollToAdjustment() {
    if (_adjustmentSectionKey.currentContext != null) {
      Scrollable.ensureVisible(
        _adjustmentSectionKey.currentContext!,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    }
  }

  void _copyIban() {
    final trimmed = widget.account.iban.trim();
    if (trimmed.isEmpty || trimmed == 'TR --') return;
    final isIban = trimmed.toUpperCase().startsWith('TR');
    final plain = trimmed.replaceAll(' ', '');
    Clipboard.setData(ClipboardData(text: plain));
    AppToast.showInfo(
      context,
      isIban ? 'IBAN kopyalandı' : 'Kart bilgisi kopyalandı',
    );
  }

  Future<void> _saveChanges() async {
    HapticFeedback.mediumImpact();
    final newBal = _parsedBalance();
    setState(() => _currentBalance = newBal);
    if (widget.account.accountId != null) {
      await ref.read(accountsProvider.notifier).updateAccount(
            id: widget.account.accountId!,
            name: widget.account.bankName,
            type: widget.account.accountType,
            balance: newBal,
            iban: (widget.account.iban == 'TR --' ||
                    widget.account.iban.trim().isEmpty)
                ? null
                : widget.account.iban,
          );
    }
    if (!mounted) return;
    Navigator.of(context).pop(newBal);
    AppToast.showSuccess(context, 'Hesap bakiyesi güncellendi.');
  }

  void _archiveAccount() {
    HapticFeedback.mediumImpact();
    AccountDetailSheets.showArchiveSheet(
      context,
      onConfirmArchive: () {
        Navigator.of(context).pop();
        AppToast.showInfo(context, 'Hesap arşivlendi.');
      },
    );
  }

  Future<void> _exportStatementPdf(
    List<AccountTransaction> transactions,
  ) async {
    try {
      final capState = ref.read(capitalProvider);
      final userName = ref.read(authProvider).name;
      final bankKey = widget.account.bankName.toLowerCase();
      final matchingEntries = capState.recentTransactions
          .where((tx) => (tx.note ?? '').toLowerCase().contains(bankKey))
          .toList();
      final exportEntries = matchingEntries.isNotEmpty
          ? matchingEntries
          : transactions
              .asMap()
              .entries
              .map(
                (e) => TransactionEntry(
                  id: 'acc_${e.key}',
                  category: widget.account.bankName,
                  amount: e.value.amount,
                  date: DateTime.now(),
                  note: e.value.merchant,
                ),
              )
              .toList();

      double incomeSum = 0;
      double expenseSum = 0;
      for (final tx in transactions) {
        if (tx.isIncome) {
          incomeSum += tx.amount;
        } else {
          expenseSum += tx.amount;
        }
      }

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
      final now = DateTime.now();
      final periodLabel = '${months[now.month - 1]} ${now.year}';

      await ReportExportService.instance.exportAndSharePdf(
        transactions: exportEntries,
        totalAssets: _currentBalance,
        monthlyIncome: incomeSum,
        monthlyExpense: expenseSum,
        dailyLimit: capState.dailySpendingLimit,
        monthlyLimit: capState.monthlySpendingLimit,
        periodLabel: periodLabel,
        userName: userName,
      );
      if (mounted) {
        AppToast.showSuccess(context, 'PDF özeti cihazınıza indirildi.');
      }
    } catch (e) {
      if (mounted) {
        AppToast.showError(context, 'PDF özeti oluşturulamadı: $e');
      }
    }
  }

  List<AccountTransaction> _resolveTransactions() {
    if (widget.account.recentTransactions.isNotEmpty) {
      return widget.account.recentTransactions;
    }
    final capState = ref.watch(capitalProvider);
    final bankKey = widget.account.bankName.toLowerCase();
    return capState.recentTransactions
        .where((tx) => (tx.note ?? '').toLowerCase().contains(bankKey))
        .take(5)
        .map(
          (tx) => AccountTransaction(
            merchant: tx.note?.isNotEmpty == true ? tx.note! : tx.category,
            subtitle:
                '${tx.date.day.toString().padLeft(2, '0')}.${tx.date.month.toString().padLeft(2, '0')}.${tx.date.year} • ${tx.category}',
            amount: tx.amount,
            isIncome: false,
            icon: Icons.receipt_outlined,
            paymentMethod: widget.account.bankName,
          ),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final diff = _diff;
    final displayBalance = diff != 0 ? _parsedBalance() : _currentBalance;
    final transactions = _resolveTransactions();

    return Scaffold(
      backgroundColor: context.bgColor,
      appBar: _buildAppBar(context),
      body: SafeArea(
        child: SingleChildScrollView(
          controller: _scrollController,
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          child: Column(
            children: [
              AccountDetailHeroCard(
                account: widget.account,
                displayBalance: displayBalance,
                onScrollToAdjustment: _scrollToAdjustment,
                onCopyIban: _copyIban,
              ),
              const SizedBox(height: 12),
              AccountDetailQuickActions(
                onEqualizeBalance: _scrollToAdjustment,
                onShowStatement: () => AccountDetailSheets.showStatementSheet(
                  context,
                  account: widget.account,
                  currentBalance: _currentBalance,
                  transactions: transactions,
                  onDownload: () => _exportStatementPdf(transactions),
                ),
              ),
              const SizedBox(height: 12),
              KeyedSubtree(
                key: _adjustmentSectionKey,
                child: AccountDetailAdjustmentCard(
                  balanceController: _balanceController,
                  diff: diff,
                  selectedReason: _selectedReason,
                  autoLedger: _autoLedger,
                  onBalanceChanged: () => setState(() {}),
                  onAdjustAmount: _adjustAmount,
                  onReasonSelected: (reason) =>
                      setState(() => _selectedReason = reason),
                  onToggleAutoLedger: () =>
                      setState(() => _autoLedger = !_autoLedger),
                ),
              ),
              const SizedBox(height: 12),
              AccountDetailTransactionsCard(
                transactions: transactions,
                onSeeAll: () {
                  HapticFeedback.selectionClick();
                  ref.read(walletInitialSubTabProvider.notifier).state = 1;
                  ref.read(currentTabProvider.notifier).state = 0;
                  Navigator.of(context).pop();
                },
              ),
              const SizedBox(height: 20),
              AccountDetailBottomActions(
                onSave: _saveChanges,
                onArchive: _archiveAccount,
              ),
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return LeitaPageAppBar(
      title: 'Hesap Detayı',
      leading: IconButton(
        icon: Icon(
          Icons.arrow_back,
          size: 24,
          color: context.textPrimary,
        ),
        onPressed: () => Navigator.of(context).pop(),
      ),
    );
  }
}
