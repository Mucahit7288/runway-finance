import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/calculation_utils.dart';
import '../../../main.dart' show currentTabProvider, walletInitialSubTabProvider;
import '../../dashboard/providers/capital_provider.dart';
import 'add_transaction_screen.dart';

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

  // Toast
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

  // ── Yardımcı: formatla ────────────────────────────────────
  String _formatInput(double val) {
    return val
        .toStringAsFixed(2)
        .replaceAll('.', ',');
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

  // ── Toast ─────────────────────────────────────────────────
  void _showToast(String msg) {
    _toastOverlay?.remove();
    _toastOverlay = OverlayEntry(
      builder: (_) => Positioned(
        top: 80,
        left: 0,
        right: 0,
        child: SafeArea(
          child: Center(
            child: AnimatedOpacity(
              opacity: 1.0,
              duration: const Duration(milliseconds: 200),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.onSurface,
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
                    const Icon(Icons.check_circle, size: 18, color: AppColors.secondaryFixed),
                    const SizedBox(width: 8),
                    Text(
                      msg,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: Colors.white,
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

  // ── IBAN Kopyalama ─────────────────────────────────────────
  void _copyIban() {
    final plain = widget.account.iban.replaceAll(' ', '');
    Clipboard.setData(ClipboardData(text: plain));
    _showToast('IBAN kopyalandı!');
  }

  // ── Kaydet ─────────────────────────────────────────────────
  void _saveChanges() {
    HapticFeedback.mediumImpact();
    final newBal = _parsedBalance();
    setState(() {
      _currentBalance = newBal;
    });
    _showToast('Hesap bakiyesi başarıyla güncellendi');
    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted) Navigator.of(context).pop(newBal);
    });
  }

  // ── Arşivle ─────────────────────────────────────────────────
  void _archiveAccount() {
    HapticFeedback.mediumImpact();
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: AppColors.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(
                color: AppColors.errorContainer,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.archive_outlined, size: 28, color: AppColors.error),
            ),
            const SizedBox(height: 16),
            const Text(
              'Hesabı Arşivle veya Pasife Al',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Bu hesap gösterim dışına alınacak ancak geçmiş hareketleri silinmeyecektir. Dilediğinizde tekrar aktif edebilirsiniz.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: AppColors.onSurfaceVariant,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: const BorderSide(color: AppColors.outlineVariant),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Vazgeç',
                        style: TextStyle(color: AppColors.onSurface)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      Navigator.of(context).pop();
                      _showToast('Hesap arşivlendi.');
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.error,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Arşivle',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showAccountStatementSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Aylık Hesap Özeti',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${widget.account.bankName} - ${widget.account.accountType}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Nisan 2026',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.onSurface,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  _SummaryRow(
                    label: 'Toplam Gelir Akışı',
                    value: '+₺65.000,00',
                    color: AppColors.secondary,
                  ),
                  const Divider(height: 20, color: AppColors.surfaceContainer),
                  _SummaryRow(
                    label: 'Toplam Harcama & Çıkış',
                    value: '-₺1.025,50',
                    color: AppColors.error,
                  ),
                  const Divider(height: 20, color: AppColors.surfaceContainer),
                  _SummaryRow(
                    label: 'Dönem Sonu Bakiye',
                    value: CalculationUtils.formatCurrency(_currentBalance),
                    color: AppColors.onSurface,
                    isBold: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: Material(
                color: AppColors.onSurface,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  onTap: () {
                    Navigator.pop(context);
                    _showToast('PDF özeti cihazınıza indirildi.');
                  },
                  borderRadius: BorderRadius.circular(14),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.download, size: 20, color: Colors.white),
                        SizedBox(width: 8),
                        Text(
                          'PDF Ekstreyi İndir / Paylaş',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _toggleCardLock() async {
    HapticFeedback.lightImpact();
    if (!_isCardLocked) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          backgroundColor: AppColors.surfaceContainerLowest,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text(
            'Kartı / Hesabı Kilitle',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
          ),
          content: const Text(
            'Hesabınızı geçici olarak kilitlemek istediğinize emin misiniz? Otomatik ödemeler ve kart işlemleri durdurulacaktır.',
            style: TextStyle(
                fontSize: 14, color: AppColors.onSurfaceVariant, height: 1.4),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Vazgeç',
                  style: TextStyle(color: AppColors.onSurface)),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              style: FilledButton.styleFrom(backgroundColor: AppColors.error),
              child: const Text('Kilitle'),
            ),
          ],
        ),
      );

      if (confirm == true) {
        setState(() => _isCardLocked = true);
        _showToast('Kartınız geçici olarak kilitlendi.');
      }
    } else {
      setState(() => _isCardLocked = false);
      _showToast('Kart kilidi başarıyla kaldırıldı.');
    }
  }

  // ─────────────────────────────────────────────────────────
  //  BUILD
  // ─────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(context),
      body: SafeArea(
        child: SingleChildScrollView(
          controller: _scrollController,
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          child: Column(
            children: [
              // 1. Hero Kart
              _buildHeroCard(),
              const SizedBox(height: 12),

              // 2. Hızlı Aksiyonlar
              _buildQuickActions(context),
              const SizedBox(height: 12),

              // 3. Bakiye Eşitleme Formu
              KeyedSubtree(
                key: _adjustmentSectionKey,
                child: _buildAdjustmentCard(),
              ),
              const SizedBox(height: 12),

              // 4. Hesap Hareketleri
              _buildTransactionsCard(),
              const SizedBox(height: 20),

              // 5. Alt Aksiyonlar
              _buildBottomActions(),
            ],
          ),
        ),
      ),
    );
  }

  // ── AppBar ─────────────────────────────────────────────────
  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: AppColors.surfaceContainerLowest.withValues(alpha: 0.88),
      elevation: 0,
      scrolledUnderElevation: 1,
      shadowColor: AppColors.outlineVariant.withValues(alpha: 0.3),
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, size: 24, color: AppColors.onSurface),
        onPressed: () => Navigator.of(context).pop(),
      ),
      title: const Text(
        'Hesap Detay Ve Bakiye Düzenleme',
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

  // ── 1. Hero Kart ───────────────────────────────────────────
  Widget _buildHeroCard() {
    final diff = _diff;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Banka + aktif rozet
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                    child: Icon(widget.account.icon,
                        size: 22, color: AppColors.onSurface),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.account.bankName,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: AppColors.onSurface,
                        ),
                      ),
                      Text(
                        widget.account.accountType,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.secondaryContainer.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.secondary,
                      ),
                    ),
                    const SizedBox(width: 5),
                    const Text(
                      'Aktif Hesap',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.secondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Bakiye
          const Text(
            'KULLANILABİLİR BAKİYE',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                // Eğer düzeltme yapıldıysa gerçek zamanlı güncelle
                diff != 0
                    ? CalculationUtils.formatCurrency(_parsedBalance())
                    : CalculationUtils.formatCurrency(_currentBalance),
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                  color: AppColors.onSurface,
                ),
              ),
              GestureDetector(
                onTap: () {
                  if (_adjustmentSectionKey.currentContext != null) {
                    Scrollable.ensureVisible(
                      _adjustmentSectionKey.currentContext!,
                      duration: const Duration(milliseconds: 350),
                      curve: Curves.easeInOut,
                    );
                  }
                },
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      Icon(Icons.edit_outlined, size: 15,
                          color: AppColors.onSurface),
                      SizedBox(width: 5),
                      Text(
                        'Düzelt',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // IBAN & Meta
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                // IBAN
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'IBAN NUMARASI',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.account.iban,
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 0.5,
                            color: AppColors.onSurface,
                          ),
                        ),
                      ],
                    ),
                    Material(
                      color: AppColors.surfaceContainer,
                      borderRadius: BorderRadius.circular(99),
                      child: InkWell(
                        onTap: _copyIban,
                        borderRadius: BorderRadius.circular(99),
                        child: Container(
                          width: 34,
                          height: 34,
                          alignment: Alignment.center,
                          child: const Icon(Icons.content_copy,
                              size: 16, color: AppColors.onSurfaceVariant),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // Şube & Hesap No
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'ŞUBE',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.account.branch,
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColors.onSurface,
                          ),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text(
                          'HESAP NO',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.account.accountNo,
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: AppColors.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── 2. Hızlı Aksiyonlar ───────────────────────────────────
  Widget _buildQuickActions(BuildContext context) {
    final actions = [
      _QuickAction(
        icon: Icons.send_outlined,
        label: 'Para Gönder',
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => const AddTransactionScreen(
                initialType: TxType.transfer,
              ),
              fullscreenDialog: true,
            ),
          );
        },
      ),
      _QuickAction(
        icon: Icons.tune,
        label: 'Bakiye Eşitle',
        onTap: () {
          if (_adjustmentSectionKey.currentContext != null) {
            Scrollable.ensureVisible(
              _adjustmentSectionKey.currentContext!,
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeInOut,
            );
          }
        },
      ),
      _QuickAction(
        icon: Icons.receipt_long_outlined,
        label: 'Hesap Özeti',
        onTap: () => _showAccountStatementSheet(context),
      ),
      _QuickAction(
        icon: _isCardLocked ? Icons.lock_open_outlined : Icons.lock_reset_outlined,
        label: _isCardLocked ? 'Kilidi Aç' : 'Kartı Kilitle',
        onTap: _toggleCardLock,
      ),
    ];

    return Row(
      children: actions
          .map(
            (a) => Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Material(
                  color: AppColors.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      a.onTap();
                    },
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: AppColors.surfaceContainerLow,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(a.icon, size: 18, color: AppColors.onSurface),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            a.label,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: AppColors.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          )
          .toList(),
    );
  }

  // ── 3. Bakiye Eşitleme Formu ──────────────────────────────
  Widget _buildAdjustmentCard() {
    final diff = _diff;
    const reasons = [
      'Manuel Düzeltme',
      'Nakit Giriş / Çıkış',
      'Faiz / Temettü',
      'Diğer Farklar',
    ];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Başlık
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    'Bakiye Eşitleme',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: AppColors.onSurface,
                    ),
                  ),
                  SizedBox(height: 3),
                  Text(
                    'Gerçek banka ekstrenizle manuel uyumlayın.',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const Icon(Icons.auto_fix_high_outlined,
                  size: 22, color: AppColors.onSurfaceVariant),
            ],
          ),
          const SizedBox(height: 16),

          // Yeni Bakiye Input
          const Text(
            'YENİ HESAP BAKİYESİ',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Row(
              children: [
                const Text(
                  '₺',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: TextField(
                    controller: _balanceController,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: AppColors.onSurface,
                    ),
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(vertical: 10),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                // – + butonlar
                Row(
                  children: [
                    _StepperBtn(
                      icon: Icons.remove,
                      onTap: () => _adjustAmount(-500),
                    ),
                    const SizedBox(width: 4),
                    _StepperBtn(
                      icon: Icons.add,
                      onTap: () => _adjustAmount(500),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Fark göstergesi
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Fark Hesaplaması:',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.3,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                Text(
                  diff == 0
                      ? '₺0,00'
                      : diff > 0
                          ? '+${CalculationUtils.formatCurrency(diff)}'
                          : '-${CalculationUtils.formatCurrency(diff.abs())}',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: diff == 0
                        ? AppColors.onSurfaceVariant
                        : diff > 0
                            ? AppColors.secondary
                            : AppColors.error,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Düzeltme Sebebi
          const Text(
            'DÜZELTME SEBEBİ',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            childAspectRatio: 3.6,
            children: reasons.map((reason) {
              final isSelected = _selectedReason == reason;
              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _selectedReason = reason);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.surfaceContainer
                        : AppColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        reason,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: isSelected
                              ? AppColors.onSurface
                              : AppColors.onSurfaceVariant,
                        ),
                      ),
                      Icon(
                        Icons.check_circle,
                        size: 16,
                        color: isSelected
                            ? AppColors.secondary
                            : Colors.transparent,
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),

          // Otomatik Kayıt Checkbox
          GestureDetector(
            onTap: () {
              HapticFeedback.lightImpact();
              setState(() => _autoLedger = !_autoLedger);
            },
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: _autoLedger
                          ? AppColors.onSurface
                          : AppColors.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: _autoLedger
                        ? const Icon(Icons.check, size: 14, color: Colors.white)
                        : null,
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Bu farkı Hesap Hareketleri geçmişine otomatik bakiye düzenleme kaydı olarak işle.',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.onSurface,
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── 4. Hesap Hareketleri ──────────────────────────────────
  Widget _buildTransactionsCard() {
    final capState = ref.watch(capitalProvider);
    final bankKey = widget.account.bankName.toLowerCase();
    final matchedFromCapital = capState.recentTransactions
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
    final txs = widget.account.recentTransactions.isNotEmpty
        ? widget.account.recentTransactions
        : matchedFromCapital;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          // Başlık
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    const Flexible(
                      child: Text(
                        'Hesap Hareketleri',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: AppColors.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${txs.length} Kayıt',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  ref.read(walletInitialSubTabProvider.notifier).state = 1;
                  ref.read(currentTabProvider.notifier).state = 0;
                  Navigator.of(context).pop();
                },
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Tümü',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    Icon(
                      Icons.arrow_forward,
                      size: 14,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // İşlem listesi
          if (txs.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Column(
                children: const [
                  Icon(Icons.receipt_long_outlined,
                      size: 40, color: AppColors.outlineVariant),
                  SizedBox(height: 8),
                  Text(
                    'Henüz hareket kaydı yok.',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            )
          else
            ...txs.map(
              (tx) => _TransactionRow(tx: tx),
            ),
        ],
      ),
    );
  }

  // ── 5. Alt Aksiyonlar ─────────────────────────────────────
  Widget _buildBottomActions() {
    return Column(
      children: [
        Material(
          color: AppColors.onSurface,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: _saveChanges,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 16),
              alignment: Alignment.center,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Icons.check, size: 20, color: Colors.white),
                  SizedBox(width: 8),
                  Text(
                    'Değişiklikleri Kaydet',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        TextButton.icon(
          style: TextButton.styleFrom(
            foregroundColor: AppColors.error,
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          ),
          onPressed: _archiveAccount,
          icon: const Icon(Icons.archive_outlined, size: 18),
          label: const Text(
            'Hesabı Arşivle veya Pasife Al',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

// ── Stepper Butonu ─────────────────────────────────────────
class _StepperBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _StepperBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceContainer,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 32,
          height: 32,
          alignment: Alignment.center,
          child: Icon(icon, size: 18, color: AppColors.onSurface),
        ),
      ),
    );
  }
}

// ── İşlem Satırı ──────────────────────────────────────────
class _TransactionRow extends StatelessWidget {
  final AccountTransaction tx;

  const _TransactionRow({required this.tx});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {},
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: tx.isIncome
                        ? AppColors.secondaryContainer.withValues(alpha: 0.4)
                        : AppColors.errorContainer.withValues(alpha: 0.4),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    tx.icon,
                    size: 20,
                    color: tx.isIncome
                        ? AppColors.secondary
                        : AppColors.error,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tx.merchant,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: AppColors.onSurface,
                        ),
                      ),
                      Text(
                        tx.subtitle,
                        style: const TextStyle(
                          fontSize: 11,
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
                      '${tx.isIncome ? '+' : '-'}${CalculationUtils.formatCurrency(tx.amount)}',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: tx.isIncome ? AppColors.secondary : AppColors.error,
                      ),
                    ),
                    Text(
                      tx.paymentMethod,
                      style: TextStyle(
                        fontSize: 11,
                        color: tx.isIncome
                            ? AppColors.secondary
                            : AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Hızlı Aksiyon Modeli ──────────────────────────────────
class _QuickAction {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final bool isBold;

  const _SummaryRow({
    required this.label,
    required this.value,
    required this.color,
    this.isBold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            color: AppColors.onSurfaceVariant,
            fontWeight: isBold ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 14,
            fontWeight: isBold ? FontWeight.w700 : FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }
}
