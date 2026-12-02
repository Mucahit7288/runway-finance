import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/theme_colors.dart';
import '../../../main.dart' show currentTabProvider, walletInitialSubTabProvider;
import '../../dashboard/providers/capital_provider.dart';
import 'widgets/account_detail_sections.dart';
import 'widgets/account_detail_sheets.dart';

// ═══════════════════════════════════════════════════════════
//  Hesap Veri Modeli
// ═══════════════════════════════════════════════════════════
class AccountInfo {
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
    required this.bankName,
    required this.accountType,
    required this.iban,
    required this.branch,
    required this.accountNo,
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
  bool _isCardLocked = false;
  OverlayEntry? _toastOverlay;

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
    _toastOverlay?.remove();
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

  void _showToast(String msg) {
    _toastOverlay?.remove();
    _toastOverlay = OverlayEntry(
      builder: (toastCtx) => Positioned(
        top: 80,
        left: 20,
        right: 20,
        child: SafeArea(
          child: Center(
            child: AnimatedOpacity(
              opacity: 1.0,
              duration: const Duration(milliseconds: 200),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: toastCtx.primaryButtonBg,
                  borderRadius: BorderRadius.circular(99),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.18),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.check_circle,
                      size: 18,
                      color: toastCtx.isDark
                          ? AppColors.secondary
                          : AppColors.secondaryFixed,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        msg,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: toastCtx.primaryButtonFg,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    Overlay.of(context).insert(_toastOverlay!);
    Future.delayed(const Duration(milliseconds: 2400), () {
      _toastOverlay?.remove();
      _toastOverlay = null;
    });
  }

  void _copyIban() {
    final plain = widget.account.iban.replaceAll(' ', '');
    Clipboard.setData(ClipboardData(text: plain));
    _showToast('IBAN kopyalandı!');
  }

  void _saveChanges() {
    HapticFeedback.mediumImpact();
    final newBal = _parsedBalance();
    setState(() => _currentBalance = newBal);
    _showToast('Hesap bakiyesi başarıyla güncellendi');
    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted) Navigator.of(context).pop(newBal);
    });
  }

  void _archiveAccount() {
    HapticFeedback.mediumImpact();
    AccountDetailSheets.showArchiveSheet(
      context,
      onConfirmArchive: () {
        Navigator.of(context).pop();
        _showToast('Hesap arşivlendi.');
      },
    );
  }

  Future<void> _toggleCardLock() async {
    HapticFeedback.lightImpact();
    if (!_isCardLocked) {
      final confirm = await AccountDetailSheets.showCardLockConfirmDialog(
        context,
      );
      if (confirm == true && mounted) {
        setState(() => _isCardLocked = true);
        _showToast('Kartınız geçici olarak kilitlendi.');
      }
    } else {
      setState(() => _isCardLocked = false);
      _showToast('Kart kilidi başarıyla kaldırıldı.');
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
                isCardLocked: _isCardLocked,
                onEqualizeBalance: _scrollToAdjustment,
                onShowStatement: () => AccountDetailSheets.showStatementSheet(
                  context,
                  account: widget.account,
                  currentBalance: _currentBalance,
                  onDownload: () =>
                      _showToast('PDF özeti cihazınıza indirildi.'),
                ),
                onToggleLock: _toggleCardLock,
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
    return AppBar(
      backgroundColor: context.cardColor.withValues(alpha: 0.88),
      elevation: 0,
      scrolledUnderElevation: 1,
      shadowColor: context.borderSubtle.withValues(alpha: 0.3),
      leading: IconButton(
        icon: Icon(
          Icons.arrow_back,
          size: 24,
          color: context.textPrimary,
        ),
        onPressed: () => Navigator.of(context).pop(),
      ),
      title: Text(
        'Hesap Detay Ve Bakiye Düzenleme',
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
        Padding(
          padding: const EdgeInsets.only(right: 14),
          child: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: context.primaryButtonBg,
            ),
            child: Icon(
              Icons.person,
              size: 18,
              color: context.primaryButtonFg,
            ),
          ),
        ),
      ],
    );
  }
}
