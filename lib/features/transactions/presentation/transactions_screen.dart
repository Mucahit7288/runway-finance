import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/calculation_utils.dart';
import '../../dashboard/providers/capital_provider.dart';
import '../../subscriptions/providers/subscriptions_provider.dart';
import 'add_transaction_screen.dart';
import 'transaction_detail_screen.dart';
import '../../debts/presentation/loan_detail_screen.dart';
import '../../debts/presentation/debts_screen.dart';
import 'account_detail_screen.dart';
import '../../../main.dart' show walletInitialSubTabProvider;

// ─────────────────────────────────────────────────────────
//  Kategori verileri (İşlem geçmişi için korundu)
// ─────────────────────────────────────────────────────────
class _CategoryOption {
  final String name;
  final String emoji;
  final IconData icon;
  const _CategoryOption(this.name, this.emoji, this.icon);
}

const List<_CategoryOption> _categories = [
  _CategoryOption('Yemek', '🍔', Icons.restaurant_outlined),
  _CategoryOption('Ulaşım', '🚌', Icons.directions_bus_outlined),
  _CategoryOption('Sigara', '🚬', Icons.smoking_rooms_outlined),
  _CategoryOption('Alışveriş', '🛒', Icons.shopping_cart_outlined),
  _CategoryOption('Eğlence', '🎮', Icons.celebration_outlined),
  _CategoryOption('Sağlık', '🏥', Icons.local_hospital_outlined),
  _CategoryOption('Fatura', '📄', Icons.bolt_outlined),
  _CategoryOption('Kahve', '☕', Icons.coffee_outlined),
  _CategoryOption('Kira', '🏠', Icons.home_outlined),
  _CategoryOption('Maaş', '💰', Icons.payments_outlined),
  _CategoryOption('Diğer', '📦', Icons.receipt_outlined),
];

_CategoryOption _optionFor(String name) {
  for (final c in _categories) {
    if (c.name == name) return c;
  }
  return const _CategoryOption('Diğer', '📦', Icons.receipt_outlined);
}

// Filtre chip'leri (geçmiş görünümü için)
const _filterLabels = ['Tümü', 'Yemek', 'Kira', 'Maaş', 'Faturalar', 'Eğlence'];

// ═══════════════════════════════════════════════════════════
//  ANA CÜZDAN EKRANI
// ═══════════════════════════════════════════════════════════
class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    final initialIndex = ref.read(walletInitialSubTabProvider);
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: (initialIndex >= 0 && initialIndex < 2) ? initialIndex : 0,
    );
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        ref.read(walletInitialSubTabProvider.notifier).state =
            _tabController.index;
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(walletInitialSubTabProvider, (prev, next) {
      if (_tabController.index != next) {
        _tabController.animateTo(next);
      }
    });

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(),
      body: SafeArea(
        child: Column(
          children: [
            // Tab bar: Cüzdan / Geçmiş
            Container(
              color: AppColors.surfaceContainerLowest,
              child: TabBar(
                controller: _tabController,
                labelColor: AppColors.onSurface,
                unselectedLabelColor: AppColors.onSurfaceVariant,
                indicatorColor: AppColors.onSurface,
                indicatorWeight: 2,
                labelStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
                tabs: const [
                  Tab(text: 'Genel Bakış'),
                  Tab(text: 'İşlem Geçmişi'),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  // Tab 1: Cüzdan Genel Bakış (HTML tasarımı)
                  _WalletOverviewTab(),
                  // Tab 2: İşlem Geçmişi (eski ekran)
                  _TransactionHistoryTab(),
                ],
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddSheet(context),
        backgroundColor: AppColors.onSurface,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: const Icon(Icons.add, size: 28),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: AppColors.surfaceContainerLowest.withValues(alpha: 0.92),
      elevation: 0,
      scrolledUnderElevation: 1,
      shadowColor: AppColors.outlineVariant.withValues(alpha: 0.3),
      titleSpacing: 20,
      title: const Text(
        'Cüzdan',
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: AppColors.onSurface,
        ),
      ),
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

  void _showAddSheet(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const AddTransactionScreen(),
        fullscreenDialog: true,
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════
//  TAB 1: CÜZDAN GENEL BAKIŞ
// ══════════════════════════════════════════════════════════

class _WalletOverviewTab extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final capitalState = ref.watch(capitalProvider);
    final subsState = ref.watch(subscriptionsProvider);

    // Toplam aktif varlık = kalan sermaye
    final totalAsset = capitalState.remainingCapital;
    // Toplam borç = aboneliklerin ödenmemişlerinin yıllık toplamı (tahmini)
    final totalSubscriptionDebt = subsState.remainingThisMonth;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Toplam Net Varlık Kartı
          _NetWorthCard(
            totalAsset: totalAsset,
            totalDebt: totalSubscriptionDebt,
          ),
          const SizedBox(height: 20),

          // 2. Hesaplar & Varlıklar
          _AccountsSection(capitalState: capitalState),
          const SizedBox(height: 20),

          // 3. Borçlar ve Taksitler (Abonelik bazlı)
          _DebtsSection(subsState: subsState),
          const SizedBox(height: 20),

          // 4. Yaklaşan Ödemeler
          _UpcomingPaymentsSection(subsState: subsState),
        ],
      ),
    );
  }
}

// ── Toplam Net Varlık Kartı ───────────────────────────────────────────────────

class _NetWorthCard extends ConsumerWidget {
  final double totalAsset;
  final double totalDebt;

  const _NetWorthCard({required this.totalAsset, required this.totalDebt});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final capitalNotifier = ref.read(capitalProvider.notifier);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Başlık + rozet
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'TOPLAM NET VARLIK',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.8,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.secondaryFixed,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.trending_up, size: 14, color: AppColors.onSurface),
                    SizedBox(width: 4),
                    Text(
                      '+%5.2 bu ay',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Tutar
          Text(
            CalculationUtils.formatCurrency(totalAsset),
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 32,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.8,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'Toplam aktif varlıklar ve borç dengesi',
            style: TextStyle(
              fontSize: 13,
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),

          // Hızlı Aksiyon Butonları
          Row(
            children: [
              Expanded(
                child: _QuickActionPill(
                  label: 'Yükle',
                  icon: Icons.add_circle_outline,
                  isPrimary: false,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const AddTransactionScreen(
                        initialType: TxType.income,
                      ),
                      fullscreenDialog: true,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _QuickActionPill(
                  label: 'Gönder',
                  icon: Icons.arrow_outward,
                  isPrimary: false,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const AddTransactionScreen(
                        initialType: TxType.transfer,
                      ),
                      fullscreenDialog: true,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _QuickActionPill(
                  label: 'Kart Ekle',
                  icon: Icons.credit_card,
                  isPrimary: true,
                  onTap: () => _showAddCardSheet(context, capitalNotifier),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showAddCardSheet(
    BuildContext context,
    CapitalNotifier capitalNotifier,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _AddCardSheet(capitalNotifier: capitalNotifier),
    );
  }

  void _showAddIncomeDialog(
    BuildContext context,
    CapitalNotifier capitalNotifier,
  ) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Gelir Yükle'),
        content: TextField(
          controller: ctrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Tutar (₺)',
            prefixIcon: Icon(Icons.attach_money),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('İptal'),
          ),
          FilledButton(
            onPressed: () {
              final val = double.tryParse(ctrl.text.replaceAll(',', '.'));
              if (val != null && val > 0) {
                capitalNotifier.addCapitalInflow(val);
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(
                    '+${CalculationUtils.formatCurrency(val)} yüklendi!',
                  ),
                  backgroundColor: AppColors.secondary,
                ));
              }
            },
            child: const Text('Yükle'),
          ),
        ],
      ),
    );
  }
}

class _AddCardSheet extends StatefulWidget {
  final CapitalNotifier capitalNotifier;
  const _AddCardSheet({required this.capitalNotifier});

  @override
  State<_AddCardSheet> createState() => _AddCardSheetState();
}

class _AddCardSheetState extends State<_AddCardSheet> {
  String _selectedType = 'Vadesiz Mevduat';
  String _selectedBank = 'Garanti BBVA';
  final _titleCtrl = TextEditingController(text: 'Maaş Hesabım');
  final _noCtrl = TextEditingController(text: 'TR82 •••• 4012');
  final _balanceCtrl = TextEditingController(text: '10.000,00');

  final List<String> _accountTypes = [
    'Vadesiz Mevduat',
    'Kredi Kartı',
    'Vadeli Birikim',
    'Yatırım Portföyü',
  ];

  final List<String> _banks = [
    'Garanti BBVA',
    'İş Bankası',
    'Yapı Kredi',
    'Akbank',
    'QNB Finansbank',
    'Papara',
    'Ziraat Bankası',
  ];

  @override
  void dispose() {
    _titleCtrl.dispose();
    _noCtrl.dispose();
    _balanceCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    HapticFeedback.mediumImpact();
    final title = _titleCtrl.text.trim();
    final balance = double.tryParse(
          _balanceCtrl.text.replaceAll('.', '').replaceAll(',', '.'),
        ) ??
        0.0;

    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen bir hesap adı girin.')),
      );
      return;
    }

    if (balance > 0 && _selectedType == 'Vadesiz Mevduat') {
      widget.capitalNotifier.addCapitalInflow(balance);
    }

    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$_selectedBank - $title başarıyla eklendi!'),
        backgroundColor: AppColors.secondary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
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
          const Text(
            'Yeni Kart veya Hesap Ekle',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Banka hesabı, kredi kartı veya birikim cüzdanı tanımlayın.',
            style: TextStyle(
              fontSize: 13,
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          // Tür Seçimi
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _accountTypes.map((type) {
                final isSelected = _selectedType == type;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(type),
                    selected: isSelected,
                    onSelected: (val) {
                      if (val) setState(() => _selectedType = type);
                    },
                    selectedColor: AppColors.onSurface,
                    backgroundColor: AppColors.surfaceContainerLow,
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isSelected ? Colors.white : AppColors.onSurface,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide.none,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 14),
          // Banka Seçimi
          DropdownButtonFormField<String>(
            value: _selectedBank,
            decoration: InputDecoration(
              labelText: 'Banka / Kurum',
              labelStyle: const TextStyle(
                  fontSize: 13, color: AppColors.onSurfaceVariant),
              filled: true,
              fillColor: AppColors.surfaceContainerLow,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            ),
            items: _banks
                .map((b) => DropdownMenuItem(
                    value: b,
                    child: Text(b, style: const TextStyle(fontSize: 14))))
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _selectedBank = v);
            },
          ),
          const SizedBox(height: 10),
          // Hesap Adı
          TextField(
            controller: _titleCtrl,
            decoration: InputDecoration(
              labelText: 'Hesap / Kart Etiketi',
              hintText: 'Örn: Maaş Hesabım',
              labelStyle: const TextStyle(
                  fontSize: 13, color: AppColors.onSurfaceVariant),
              filled: true,
              fillColor: AppColors.surfaceContainerLow,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            ),
          ),
          const SizedBox(height: 10),
          // IBAN / Kart No
          TextField(
            controller: _noCtrl,
            decoration: InputDecoration(
              labelText: 'IBAN veya Kartın Son 4 Hanesi',
              hintText: 'Örn: TR82 ... 4012 veya •••• 1234',
              labelStyle: const TextStyle(
                  fontSize: 13, color: AppColors.onSurfaceVariant),
              filled: true,
              fillColor: AppColors.surfaceContainerLow,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            ),
          ),
          const SizedBox(height: 10),
          // Bakiye / Limit
          TextField(
            controller: _balanceCtrl,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: _selectedType == 'Kredi Kartı'
                  ? 'Kredi Limiti (₺)'
                  : 'Mevcut Bakiye (₺)',
              prefixText: '₺ ',
              labelStyle: const TextStyle(
                  fontSize: 13, color: AppColors.onSurfaceVariant),
              filled: true,
              fillColor: AppColors.surfaceContainerLow,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            ),
          ),
          const SizedBox(height: 20),
          // Ekle butonu
          SizedBox(
            width: double.infinity,
            child: Material(
              color: AppColors.onSurface,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                onTap: _submit,
                borderRadius: BorderRadius.circular(14),
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Center(
                    child: Text(
                      'Hesabı Ekle',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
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

class _QuickActionPill extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isPrimary;
  final VoidCallback onTap;

  const _QuickActionPill({
    required this.label,
    required this.icon,
    required this.isPrimary,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isPrimary ? AppColors.onSurface : AppColors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(50),
      child: InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        borderRadius: BorderRadius.circular(50),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: isPrimary ? Colors.white : AppColors.onSurface,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: isPrimary ? Colors.white : AppColors.onSurface,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Hesaplar & Varlıklar ──────────────────────────────────────────────────────

class _AccountsSection extends StatelessWidget {
  final CapitalState capitalState;
  const _AccountsSection({required this.capitalState});

  @override
  Widget build(BuildContext context) {
    final total = capitalState.remainingCapital;
    // Kurgusal hesap dağılımı — gerçek çoklu hesap desteği ileride eklenecek
    final vadesiz = total * 0.36;
    final vadeli = total * 0.45;
    final yatirim = total * 0.19;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Başlık
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Hesaplar & Varlıklar',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurface,
                ),
              ),
              const Text(
                '3 HESAP',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Hesap listesi kartı
        Container(
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              _AccountTile(
                icon: Icons.account_balance_outlined,
                title: 'Vadesiz Mevduat',
                subtitle: 'TR82 •••• 4012',
                amount: vadesiz,
                badge: 'Kullanılabilir',
                badgeColor: AppColors.secondary,
                isLast: false,
              ),
              _AccountTile(
                icon: Icons.savings_outlined,
                title: 'Vadeli Birikim',
                subtitle: '%42.5 Yıllık Getiri',
                amount: vadeli,
                badge: 'Vade: 18 Nis',
                badgeColor: AppColors.onSurfaceVariant,
                isLast: false,
              ),
              _AccountTile(
                icon: Icons.monitoring_outlined,
                title: 'Yatırım Portföyü',
                subtitle: 'BIST & Fon Sepeti',
                amount: yatirim,
                badge: '+%14.2 Toplam',
                badgeColor: AppColors.secondary,
                isLast: true,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AccountTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final double amount;
  final String badge;
  final Color badgeColor;
  final bool isLast;

  const _AccountTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.badge,
    required this.badgeColor,
    required this.isLast,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            // Her hesap için AccountInfo oluştur
            final accountInfo = AccountInfo(
              bankName: 'Garanti BBVA',
              accountType: title,
              iban: 'TR32 0006 2000 0012 4012',
              branch: '402 - Maslak',
              accountNo: '6294012',
              balance: amount,
              icon: icon,
              isActive: true,
              recentTransactions: const [
                AccountTransaction(
                  merchant: 'Starbucks',
                  subtitle: 'Kahve & İçecek · Dün 14:32',
                  amount: 185,
                  isIncome: false,
                  icon: Icons.local_cafe_outlined,
                  paymentMethod: 'Temassız',
                ),
                AccountTransaction(
                  merchant: 'Maaş Ödemesi',
                  subtitle: 'Gelir · 1 Nis 09:00',
                  amount: 65000,
                  isIncome: true,
                  icon: Icons.work_outline,
                  paymentMethod: 'EFT',
                ),
                AccountTransaction(
                  merchant: 'Migros',
                  subtitle: 'Market · 31 Mar 19:11',
                  amount: 840.50,
                  isIncome: false,
                  icon: Icons.shopping_cart_outlined,
                  paymentMethod: 'Kart',
                ),
              ],
            );
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => AccountDetailScreen(account: accountInfo),
              ),
            );
          },
          borderRadius: isLast
              ? const BorderRadius.only(
                  bottomLeft: Radius.circular(12),
                  bottomRight: Radius.circular(12),
                )
              : BorderRadius.zero,

          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.surfaceContainer,
                  ),
                  child: Icon(icon, size: 20, color: AppColors.onSurface),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: AppColors.onSurface,
                        ),
                      ),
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
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      CalculationUtils.formatCurrency(amount),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.onSurface,
                      ),
                    ),
                    Text(
                      badge,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: badgeColor,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (!isLast)
          const Divider(
            height: 1,
            indent: 66,
            color: AppColors.surfaceVariant,
          ),
      ],
    );
  }
}

// ── Borçlar ve Taksitler ──────────────────────────────────────────────────────

class _DebtsSection extends StatelessWidget {
  final SubscriptionsState subsState;
  const _DebtsSection({required this.subsState});

  @override
  Widget build(BuildContext context) {
    final totalDebt = subsState.totalMonthly * 12; // Yıllık toplam abonelik
    final remaining = subsState.remainingThisMonth;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Borçlar ve Taksitler',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurface,
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Toplam: ${CalculationUtils.formatCurrency(remaining)}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const DebtsScreen(),
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Text(
                            'Yönet',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.onSurface,
                            ),
                          ),
                          SizedBox(width: 2),
                          Icon(
                            Icons.chevron_right,
                            size: 14,
                            color: AppColors.onSurface,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Kurgusal Konut Kredisi Kartı
        _DebtCard(
          icon: Icons.home_work_outlined,
          title: 'Konut Kredisi',
          subtitle: 'Kalan: ₺145.000 / 36 Ay',
          badge: '24/60 Taksit',
          badgeColor: AppColors.onSurfaceVariant,
          badgeBg: AppColors.surfaceContainerHigh,
          progressPercent: 0.60,
          progressColor: AppColors.onSurface,
          leftLabel: 'Ödenen: ₺215.000',
          rightLabel: 'Aylık: ₺12.500,00',
          rightLabelBold: true,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => LoanDetailScreen(
                loan: LoanInfo(
                  bankName: 'Garanti BBVA',
                  loanType: 'Konut Kredisi',
                  icon: Icons.home_outlined,
                  originalAmount: 600000,
                  remainingAmount: 420500,
                  monthlyPayment: 18240,
                  monthlyInterestRate: 2.89,
                  totalInstallments: 60,
                  paidInstallments: 32,
                  dueDayOfMonth: 15,
                  startDate: DateTime(2022, 3, 15),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),

        // Kredi Kartı Ekstresi
        _DebtCard(
          icon: Icons.credit_score_outlined,
          title: 'Platin Kart Ekstresi',
          subtitle: 'Limit Kullanımı: %34',
          badge: 'Son 3 Gün',
          badgeColor: AppColors.error,
          badgeBg: AppColors.errorContainer,
          progressPercent: 0.34,
          progressColor: AppColors.error,
          leftLabel: 'Asgari: ₺1.690,00',
          rightLabel: '₺8.450,00',
          rightLabelBold: true,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => LoanDetailScreen(
                loan: LoanInfo(
                  bankName: 'Garanti BBVA',
                  loanType: 'Platin Kart Ekstresi',
                  icon: Icons.credit_card_outlined,
                  originalAmount: 25000,
                  remainingAmount: 8450,
                  monthlyPayment: 1690,
                  monthlyInterestRate: 4.50,
                  totalInstallments: 12,
                  paidInstallments: 8,
                  dueDayOfMonth: 28,
                  startDate: DateTime(2024, 1, 28),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DebtCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String badge;
  final Color badgeColor;
  final Color badgeBg;
  final double progressPercent;
  final Color progressColor;
  final String leftLabel;
  final String rightLabel;
  final bool rightLabelBold;
  final VoidCallback? onTap;

  const _DebtCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.badgeColor,
    required this.badgeBg,
    required this.progressPercent,
    required this.progressColor,
    required this.leftLabel,
    required this.rightLabel,
    required this.rightLabelBold,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap != null ? () {
          HapticFeedback.selectionClick();
          onTap!();
        } : null,
        borderRadius: BorderRadius.circular(12),
        child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        boxShadow: onTap == null ? [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ] : null,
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
                  shape: BoxShape.circle,
                  color: AppColors.surfaceContainer,
                ),
                child: Icon(icon, size: 20, color: AppColors.onSurface),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: AppColors.onSurface,
                      ),
                    ),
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
              // Badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  badge,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: badgeColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progressPercent.clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: AppColors.surfaceContainerHigh,
              valueColor: AlwaysStoppedAnimation<Color>(progressColor),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                leftLabel,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              Text(
                rightLabel,
                style: TextStyle(
                  fontSize: rightLabelBold ? 14 : 11,
                  fontWeight: rightLabelBold ? FontWeight.w600 : FontWeight.normal,
                  color: AppColors.onSurface,
                ),
              ),
            ],
          ),
        ],
      ),
        ), // Container
      ), // InkWell
    ); // Material
  }
}

// ── Yaklaşan Ödemeler ─────────────────────────────────────────────────────────

class _UpcomingPaymentsSection extends ConsumerWidget {
  final SubscriptionsState subsState;
  const _UpcomingPaymentsSection({required this.subsState});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Yaklaşan 14 gün içindeki abonelikler
    final upcoming = subsState.items
        .where((s) => s.isActive && !s.isPaidThisMonth && s.daysUntilPayment <= 14)
        .toList()
      ..sort((a, b) => a.daysUntilPayment.compareTo(b.daysUntilPayment));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Yaklaşan Ödemeler',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurface,
                ),
              ),
              const Text(
                'BU HAFTA',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Eğer gerçek yaklaşan abonelik yoksa statik örnek göster
        if (upcoming.isEmpty)
          _StaticUpcomingPayments()
        else
          Container(
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: upcoming.asMap().entries.map((entry) {
                final i = entry.key;
                final sub = entry.value;
                final isLast = i == upcoming.length - 1;
                return _UpcomingPaymentTile(
                  sub: sub,
                  isLast: isLast,
                  onPay: () {
                    ref.read(subscriptionsProvider.notifier).togglePaid(sub.id);
                    ref.read(capitalProvider.notifier).addManualExpense(
                          category: sub.category,
                          amount: sub.amount,
                          note: '${sub.emoji} ${sub.name} – Abonelik',
                        );
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text('${sub.name} ödendi!'),
                      backgroundColor: AppColors.secondary,
                    ));
                  },
                );
              }).toList(),
            ),
          ),
      ],
    );
  }
}

class _UpcomingPaymentTile extends StatelessWidget {
  final SubscriptionItem sub;
  final bool isLast;
  final VoidCallback onPay;

  const _UpcomingPaymentTile({
    required this.sub,
    required this.isLast,
    required this.onPay,
  });

  String _dateLabel() {
    final now = DateTime.now();
    final days = sub.daysUntilPayment;
    final target = now.add(Duration(days: days));
    const months = [
      '', 'OCA', 'ŞUB', 'MAR', 'NİS', 'MAY', 'HAZ',
      'TEM', 'AĞU', 'EYL', 'EKİ', 'KAS', 'ARA',
    ];
    return '${target.day} ${months[target.month]}';
  }

  IconData _iconForSub() {
    final n = sub.name.toLowerCase();
    if (n.contains('elektrik') || n.contains('fatura')) return Icons.bolt_outlined;
    if (n.contains('internet') || n.contains('fiber')) return Icons.wifi_outlined;
    if (n.contains('kredi') || n.contains('kart')) return Icons.credit_card_outlined;
    return Icons.calendar_today_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final isUrgent = sub.daysUntilPayment <= 3;

    return Column(
      children: [
        InkWell(
          onTap: onPay,
          borderRadius: isLast
              ? const BorderRadius.only(
                  bottomLeft: Radius.circular(12),
                  bottomRight: Radius.circular(12),
                )
              : BorderRadius.zero,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.surfaceContainer,
                  ),
                  child: Icon(_iconForSub(), size: 18, color: AppColors.onSurface),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            sub.name,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: AppColors.onSurface,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 1),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceContainerHigh,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              _dateLabel(),
                              style: const TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w600,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Text(
                        sub.category,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  CalculationUtils.formatCurrency(sub.amount),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(width: 8),
                // Öde / Detay butonu
                GestureDetector(
                  onTap: onPay,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: isUrgent ? AppColors.onSurface : AppColors.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      isUrgent ? 'Öde' : 'Detay',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: isUrgent ? Colors.white : AppColors.onSurface,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (!isLast)
          const Divider(
            height: 1,
            indent: 60,
            color: AppColors.surfaceVariant,
          ),
      ],
    );
  }
}

/// Abonelik yoksa statik örnek ödemeler göster
class _StaticUpcomingPayments extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final payments = [
      _StaticPayment(
        icon: Icons.credit_card_outlined,
        title: 'Kredi Kartı Asgari',
        date: '12 NİS',
        subtitle: 'Garanti BBVA Platin',
        amount: '₺8.450,00',
        isPrimary: true,
      ),
      _StaticPayment(
        icon: Icons.bolt_outlined,
        title: 'Elektrik & Su Faturası',
        date: '15 NİS',
        subtitle: 'Otomatik Talimatlı',
        amount: '₺1.240,00',
        isPrimary: false,
      ),
      _StaticPayment(
        icon: Icons.wifi_outlined,
        title: 'Fiber İnternet',
        date: '18 NİS',
        subtitle: 'Superonline',
        amount: '₺380,00',
        isPrimary: false,
      ),
    ];

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: payments.asMap().entries.map((entry) {
          final i = entry.key;
          final p = entry.value;
          final isLast = i == payments.length - 1;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.surfaceContainer,
                      ),
                      child: Icon(p.icon, size: 18, color: AppColors.onSurface),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                p.title,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.onSurface,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 1),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceContainerHigh,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  p.date,
                                  style: const TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Text(
                            p.subtitle,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      p.amount,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.onSurface,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: p.isPrimary
                            ? AppColors.onSurface
                            : AppColors.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        p.isPrimary ? 'Öde' : 'Detay',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: p.isPrimary ? Colors.white : AppColors.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (!isLast)
                const Divider(
                  height: 1,
                  indent: 60,
                  color: AppColors.surfaceVariant,
                ),
            ],
          );
        }).toList(),
      ),
    );
  }
}

class _StaticPayment {
  final IconData icon;
  final String title;
  final String date;
  final String subtitle;
  final String amount;
  final bool isPrimary;

  const _StaticPayment({
    required this.icon,
    required this.title,
    required this.date,
    required this.subtitle,
    required this.amount,
    required this.isPrimary,
  });
}

// ══════════════════════════════════════════════════════════
//  TAB 2: İŞLEM GEÇMİŞİ (Eski ekran, korundu + iyileştirildi)
// ══════════════════════════════════════════════════════════

class _TransactionHistoryTab extends ConsumerStatefulWidget {
  @override
  ConsumerState<_TransactionHistoryTab> createState() =>
      _TransactionHistoryTabState();
}

class _TransactionHistoryTabState
    extends ConsumerState<_TransactionHistoryTab> {
  String _activeFilter = 'Tümü';
  String _searchQuery = '';
  bool _isSearching = false;
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(capitalProvider);
    final all = state.recentTransactions;

    final filtered = all.where((t) {
      final matchFilter = _activeFilter == 'Tümü' ||
          t.category.toLowerCase().contains(_activeFilter.toLowerCase());
      final matchSearch = _searchQuery.isEmpty ||
          t.category.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          (t.note ?? '').toLowerCase().contains(_searchQuery.toLowerCase());
      return matchFilter && matchSearch;
    }).toList();

    final grouped = _groupByDate(filtered);

    return Column(
      children: [
        // Arama + Filtre Satırı
        Container(
          color: AppColors.surface,
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchCtrl,
                  style: const TextStyle(
                      color: AppColors.onSurface, fontSize: 14),
                  onChanged: (v) => setState(() => _searchQuery = v),
                  decoration: InputDecoration(
                    hintText: 'İşlem ara...',
                    hintStyle: const TextStyle(
                        color: AppColors.onSurfaceVariant, fontSize: 14),
                    prefixIcon: const Icon(Icons.search,
                        color: AppColors.onSurfaceVariant, size: 20),
                    filled: true,
                    fillColor: AppColors.surfaceContainerLow,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
        ),

        // Filtre Chip'leri
        _FilterBar(
          activeFilter: _activeFilter,
          onFilterChanged: (f) => setState(() => _activeFilter = f),
        ),

        // İşlem Listesi
        Expanded(
          child: filtered.isEmpty
              ? _buildEmptyState()
              : ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                  children: grouped.entries.map((entry) {
                    return _DateGroup(
                      label: entry.key,
                      transactions: entry.value,
                    );
                  }).toList(),
                ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(
                Icons.receipt_long_outlined,
                size: 36,
                color: AppColors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'İşlem bulunamadı',
              style: TextStyle(
                color: AppColors.onSurface,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Sağ alttaki + butonuyla\nharcama veya gelir ekleyebilirsin.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.onSurfaceVariant,
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Map<String, List<TransactionEntry>> _groupByDate(
      List<TransactionEntry> transactions) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    const monthNames = [
      '', 'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
      'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık',
    ];

    final result = <String, List<TransactionEntry>>{};
    for (final t in transactions) {
      final d = DateTime(t.date.year, t.date.month, t.date.day);
      String label;
      if (d == today) {
        label = 'Bugün';
      } else if (d == yesterday) {
        label = 'Dün, ${t.date.day} ${monthNames[t.date.month]}';
      } else {
        label = '${t.date.day} ${monthNames[t.date.month]}';
      }
      result.putIfAbsent(label, () => []).add(t);
    }
    return result;
  }
}

// ── Filtre Bar ────────────────────────────────────────────────────────────────

class _FilterBar extends StatelessWidget {
  final String activeFilter;
  final ValueChanged<String> onFilterChanged;

  const _FilterBar({
    required this.activeFilter,
    required this.onFilterChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.fromLTRB(20, 4, 0, 10),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: _filterLabels.map((label) {
            final isActive = label == activeFilter;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: GestureDetector(
                onTap: () => onFilterChanged(label),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: isActive
                        ? AppColors.onSurface
                        : AppColors.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(9999),
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isActive ? Colors.white : AppColors.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

// ── Tarih Grubu ───────────────────────────────────────────────────────────────

class _DateGroup extends StatelessWidget {
  final String label;
  final List<TransactionEntry> transactions;

  const _DateGroup({required this.label, required this.transactions});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          clipBehavior: Clip.hardEdge,
          child: Column(
            children: transactions.asMap().entries.map((entry) {
              final i = entry.key;
              final tx = entry.value;
              final isLast = i == transactions.length - 1;
              return _TransactionTile(tx: tx, isLast: isLast);
            }).toList(),
          ),
        ),
      ],
    );
  }
}

// ── İşlem Satırı ─────────────────────────────────────────────────────────────

class _TransactionTile extends StatelessWidget {
  final TransactionEntry tx;
  final bool isLast;

  const _TransactionTile({required this.tx, required this.isLast});

  bool get _isIncome =>
      tx.category == 'Maaş' || (tx.note?.toLowerCase().contains('gelir') ?? false);

  bool get _isImpulse =>
      tx.date.hour >= AppConstants.impulseStartHour &&
      tx.date.hour < AppConstants.impulseEndHour;

  @override
  Widget build(BuildContext context) {
    final option = _optionFor(tx.category);
    final isIncome = _isIncome;

    return InkWell(
      onTap: () => _showDetail(context),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: isIncome
                        ? AppColors.secondaryFixed
                        : AppColors.surfaceContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    option.icon,
                    size: 20,
                    color: isIncome ? AppColors.secondary : AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              tx.category,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: AppColors.onSurface,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (_isImpulse) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 5, vertical: 1),
                              decoration: BoxDecoration(
                                color: AppColors.errorContainer,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                '🌙 Dürtüsel',
                                style: TextStyle(
                                  fontSize: 9,
                                  color: AppColors.error,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      Text(
                        tx.note?.isNotEmpty == true ? tx.note! : option.emoji,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      isIncome
                          ? '+ ${CalculationUtils.formatCurrency(tx.amount)}'
                          : '- ${CalculationUtils.formatCurrency(tx.amount)}',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: isIncome ? AppColors.secondary : AppColors.onSurface,
                      ),
                    ),
                    Text(
                      '${tx.date.hour.toString().padLeft(2, '0')}:${tx.date.minute.toString().padLeft(2, '0')}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (!isLast)
            const Divider(
              height: 1,
              indent: 68,
              color: AppColors.surfaceVariant,
            ),
        ],
      ),
    );
  }

  void _showDetail(BuildContext context) {
    HapticFeedback.selectionClick();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TransactionDetailScreen(transaction: tx),
      ),
    );
  }
}

// ── İşlem Detay Sheet ─────────────────────────────────────────────────────────

class _TxDetailSheet extends StatelessWidget {
  final TransactionEntry tx;
  const _TxDetailSheet({required this.tx});

  bool get _isIncome =>
      tx.category == 'Maaş' || (tx.note?.toLowerCase().contains('gelir') ?? false);

  @override
  Widget build(BuildContext context) {
    final option = _optionFor(tx.category);
    final isIncome = _isIncome;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: isIncome
                    ? AppColors.secondaryFixed
                    : AppColors.surfaceContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(
                option.icon,
                size: 30,
                color: isIncome ? AppColors.secondary : AppColors.onSurface,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              tx.category,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              isIncome
                  ? '+ ${CalculationUtils.formatCurrency(tx.amount)}'
                  : '- ${CalculationUtils.formatCurrency(tx.amount)}',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                color: isIncome ? AppColors.secondary : AppColors.onSurface,
              ),
            ),
            const SizedBox(height: 20),
            const Divider(color: AppColors.surfaceVariant),
            const SizedBox(height: 12),
            _detailRow(
              'Tarih',
              '${tx.date.day.toString().padLeft(2, '0')}.${tx.date.month.toString().padLeft(2, '0')}.${tx.date.year}',
            ),
            _detailRow(
              'Saat',
              '${tx.date.hour.toString().padLeft(2, '0')}:${tx.date.minute.toString().padLeft(2, '0')}',
            ),
            if (tx.note?.isNotEmpty == true) _detailRow('Not', tx.note!),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.onSurface,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () => Navigator.pop(context),
                child: const Text('Kapat'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.onSurfaceVariant,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppColors.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════
//  MANUEL HARCAMA FORMU (Bottom Sheet)
// ══════════════════════════════════════════════════════════

class _ManualExpenseForm extends ConsumerStatefulWidget {
  const _ManualExpenseForm();

  @override
  ConsumerState<_ManualExpenseForm> createState() => _ManualExpenseFormState();
}

class _ManualExpenseFormState extends ConsumerState<_ManualExpenseForm> {
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  String _selectedCategory = 'Yemek';
  bool _isIncome = false;

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Başlık + Tip Toggle
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _isIncome ? 'Gelir Ekle' : 'Gider Ekle',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      _ToggleBtn(
                        label: 'Gider',
                        active: !_isIncome,
                        activeColor: AppColors.error,
                        onTap: () => setState(() => _isIncome = false),
                      ),
                      _ToggleBtn(
                        label: 'Gelir',
                        active: _isIncome,
                        activeColor: AppColors.secondary,
                        onTap: () => setState(() => _isIncome = true),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Tutar
            const Text(
              'Tutar (₺)',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _amountCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AppColors.onSurface,
              ),
              decoration: InputDecoration(
                hintText: '0,00',
                prefixText: '₺ ',
                prefixStyle: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onSurface,
                ),
                filled: true,
                fillColor: AppColors.surfaceContainerLow,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.surfaceVariant),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                      color: AppColors.onSurface, width: 1.5),
                ),
              ),
              autofocus: true,
            ),
            const SizedBox(height: 16),

            // Kategori
            const Text(
              'Kategori',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _categories.map((cat) {
                final selected = _selectedCategory == cat.name;
                return GestureDetector(
                  onTap: () => setState(() => _selectedCategory = cat.name),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.onSurface
                          : AppColors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(cat.emoji, style: const TextStyle(fontSize: 14)),
                        const SizedBox(width: 4),
                        Text(
                          cat.name,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: selected
                                ? Colors.white
                                : AppColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            // Not
            const Text(
              'Not (opsiyonel)',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _noteCtrl,
              style: const TextStyle(
                  color: AppColors.onSurface, fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Açıklama ekle...',
                hintStyle: const TextStyle(color: AppColors.outlineVariant),
                prefixIcon: const Icon(Icons.note_outlined,
                    color: AppColors.onSurfaceVariant, size: 18),
                filled: true,
                fillColor: AppColors.surfaceContainerLow,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.surfaceVariant),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Kaydet Butonu
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: _isIncome ? AppColors.secondary : AppColors.onSurface,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: Icon(
                  _isIncome ? Icons.add_circle_outline : Icons.remove_circle_outline,
                  size: 20,
                ),
                label: Text(
                  _isIncome ? 'Gelir Ekle' : 'Gider Ekle',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onPressed: _onSave,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _onSave() {
    final val = double.tryParse(_amountCtrl.text.replaceAll(',', '.'));
    if (val == null || val <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen geçerli bir tutar girin.')),
      );
      return;
    }

    if (_isIncome) {
      ref.read(capitalProvider.notifier).addCapitalInflow(val);
    } else {
      ref.read(capitalProvider.notifier).addManualExpense(
            category: _selectedCategory,
            amount: val,
            note: _noteCtrl.text.isEmpty ? null : _noteCtrl.text,
          );
    }

    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isIncome
              ? '+${CalculationUtils.formatCurrency(val)} gelir eklendi!'
              : '-${CalculationUtils.formatCurrency(val)} $_selectedCategory eklendi!',
        ),
        backgroundColor:
            _isIncome ? AppColors.secondary : AppColors.onSurface,
      ),
    );
  }
}

// ── Toggle Buton ──────────────────────────────────────────────────────────────

class _ToggleBtn extends StatelessWidget {
  final String label;
  final bool active;
  final Color activeColor;
  final VoidCallback onTap;

  const _ToggleBtn({
    required this.label,
    required this.active,
    required this.activeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: active ? activeColor : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: active ? Colors.white : AppColors.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
