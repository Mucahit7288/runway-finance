import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/calculation_utils.dart';
import '../../../services/ai_vision_service.dart';
import '../../auth/providers/auth_provider.dart';
import '../../dashboard/providers/capital_provider.dart';
import 'add_transaction_screen.dart';
import 'transaction_detail_screen.dart';
import '../providers/account_provider.dart';
import '../../settings/presentation/profile_security_screen.dart';
import '../../../main.dart' show walletInitialSubTabProvider;
import 'widgets/wallet_overview_cards.dart';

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
                  // Tab 1: Cüzdan Genel Bakış
                  WalletOverviewTab(
                    onAddAccount: () => _showAddOrEditAccountSheet(context, ref),
                    onEditAccount: (account) => _showAddOrEditAccountSheet(
                      context,
                      ref,
                      accountToEdit: account,
                    ),
                    onDeleteAccount: (account) =>
                        _confirmDeleteAccount(context, ref, account),
                  ),
                  // Tab 2: İşlem Geçmişi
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
          child: GestureDetector(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ProfileSecurityScreen()),
              );
            },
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

// ── Hesap Ekleme / Düzenleme Sheet ───────────────────────────────────────────

void _showAddOrEditAccountSheet(
  BuildContext context,
  WidgetRef ref, {
  AccountItem? accountToEdit,
}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surfaceContainerLowest,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _AddOrEditAccountSheet(accountToEdit: accountToEdit),
  );
}

void _confirmDeleteAccount(
  BuildContext context,
  WidgetRef ref,
  AccountItem account,
) {
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text(
        'Hesabı Sil',
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppColors.onSurface,
        ),
      ),
      content: Text(
        '\'${account.name}\' hesabını silmek istediğinize emin misiniz? Bu işlem geri alınamaz.',
        style: const TextStyle(fontSize: 14, color: AppColors.onSurfaceVariant),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Vazgeç', style: TextStyle(color: AppColors.onSurfaceVariant)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.error,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
          onPressed: () {
            Navigator.pop(ctx);
            ref.read(accountsProvider.notifier).deleteAccount(account.id);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('\'${account.name}\' hesabı silindi.'),
                duration: const Duration(seconds: 2),
              ),
            );
          },
          child: const Text('Sil'),
        ),
      ],
    ),
  );
}

class _AddOrEditAccountSheet extends ConsumerStatefulWidget {
  final AccountItem? accountToEdit;
  const _AddOrEditAccountSheet({this.accountToEdit});

  @override
  ConsumerState<_AddOrEditAccountSheet> createState() =>
      _AddOrEditAccountSheetState();
}

class _AddOrEditAccountSheetState
    extends ConsumerState<_AddOrEditAccountSheet> {
  late String _selectedType;
  late final TextEditingController _nameCtrl;
  late final TextEditingController _balanceCtrl;
  late final TextEditingController _ibanCtrl;

  final List<String> _accountTypes = [
    'Banka Hesabı',
    'Kredi Kartı',
    'Nakit Cüzdan',
    'Yatırım Hesabı',
  ];

  bool _isAiScanning = false;

  Future<void> _scanAccountWithAi() async {
    final picker = ImagePicker();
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
                'Banka Ekran Görüntüsü Yükle',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined, color: AppColors.primary),
                title: const Text('Galeriden Seç'),
                onTap: () => Navigator.pop(ctx, ImageSource.gallery),
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined, color: AppColors.primary),
                title: const Text('Kamera ile Çek'),
                onTap: () => Navigator.pop(ctx, ImageSource.camera),
              ),
            ],
          ),
        ),
      ),
    );

    if (source == null) return;
    try {
      final picked = await picker.pickImage(source: source);
      if (picked == null) return;

      setState(() => _isAiScanning = true);
      final apiKey = ref.read(authProvider).geminiApiKey;
      final file = File(picked.path);
      final result = await AiVisionService.instance.analyzeAccountScreenshot(
        image: file,
        apiKey: apiKey,
      );

      if (!mounted) return;
      final parsedBalance = (result['balance'] as num?)?.toDouble() ?? 0.0;
      setState(() {
        _isAiScanning = false;
        if (result['accountName'] != null && result['accountName'].toString().isNotEmpty) {
          _nameCtrl.text = result['accountName'].toString();
        } else if (result['bankName'] != null) {
          _nameCtrl.text = result['bankName'].toString();
        }
        if (result['accountType'] != null) {
          final t = result['accountType'].toString();
          if (_accountTypes.contains(t)) {
            _selectedType = t;
          }
        }
        if (parsedBalance > 0) {
          _balanceCtrl.text = parsedBalance.toStringAsFixed(2).replaceAll('.', ',');
        }
      });

      if (parsedBalance <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result['note']?.toString().isNotEmpty == true
                  ? result['note'].toString()
                  : 'Bakiye otomatik okunamadı, lütfen bakiyeyi manuel girin.',
            ),
            backgroundColor: AppColors.error,
          ),
        );
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✨ Hesap bilgileri ekran görüntüsünden aktarıldı!'),
          backgroundColor: AppColors.primary,
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _isAiScanning = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Görsel okunamadı: $e')),
        );
      }
    }
  }

  @override
  void initState() {
    super.initState();
    final edit = widget.accountToEdit;
    _selectedType = edit?.type ?? 'Banka Hesabı';
    _nameCtrl = TextEditingController(text: edit?.name ?? '');
    _balanceCtrl = TextEditingController(
      text: edit != null ? edit.balance.toStringAsFixed(2).replaceAll('.', ',') : '',
    );
    _ibanCtrl = TextEditingController(text: edit?.iban ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _balanceCtrl.dispose();
    _ibanCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    HapticFeedback.mediumImpact();
    final name = _nameCtrl.text.trim();
    final rawBalance = _balanceCtrl.text.replaceAll('.', '').replaceAll(',', '.');
    final balance = double.tryParse(rawBalance) ?? 0.0;
    final iban = _ibanCtrl.text.trim().isEmpty ? null : _ibanCtrl.text.trim();

    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen hesap adını girin.')),
      );
      return;
    }

    final notifier = ref.read(accountsProvider.notifier);
    if (widget.accountToEdit != null) {
      await notifier.updateAccount(
        id: widget.accountToEdit!.id,
        name: name,
        type: _selectedType,
        balance: balance,
        iban: iban,
      );
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('\'$name\' hesabı güncellendi.'),
            backgroundColor: AppColors.secondary,
          ),
        );
      }
    } else {
      await notifier.addAccount(
        name: name,
        type: _selectedType,
        balance: balance,
        iban: iban,
      );
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('\'$name\' hesabı başarıyla eklendi!'),
            backgroundColor: AppColors.secondary,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.accountToEdit != null;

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
            Text(
              isEdit ? 'Hesabı Düzenle' : 'Yeni Hesap Ekle',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Banka hesabı, kredi kartı veya nakit cüzdanınızı tanımlayın.',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.onSurfaceVariant,
              ),
            ),
            if (!isEdit) ...[
              const SizedBox(height: 12),
              InkWell(
                onTap: _isAiScanning ? null : _scanAccountWithAi,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColors.primary.withValues(alpha: 0.08),
                        AppColors.surfaceContainerHigh,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.15),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (_isAiScanning)
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      else
                        const Icon(Icons.auto_awesome,
                            size: 20, color: AppColors.primary),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          _isAiScanning
                              ? 'Görsel Analiz Ediliyor...'
                              : '📸 Ekran Görüntüsü ile Otomatik Ekle (AI)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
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
          // Hesap Adı
          TextField(
            controller: _nameCtrl,
            decoration: InputDecoration(
              labelText: 'Hesap Adı',
              hintText: 'Örn: Akbank, Ziraat, Nakit',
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
          // IBAN / Ekstra Bilgi
          TextField(
            controller: _ibanCtrl,
            decoration: InputDecoration(
              labelText: 'IBAN veya Kart Numarası (Opsiyonel)',
              hintText: 'Örn: TR82 ... veya •••• 1234',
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
          // Güncel Bakiye
          TextField(
            controller: _balanceCtrl,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Güncel Bakiye (₺)',
              hintText: '0,00',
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
          // Kaydet butonu
          SizedBox(
            width: double.infinity,
            child: Material(
              color: AppColors.onSurface,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                onTap: _submit,
                borderRadius: BorderRadius.circular(14),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Center(
                    child: Text(
                      isEdit ? 'Değişiklikleri Kaydet' : 'Hesabı Ekle',
                      style: const TextStyle(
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
      ),
    );
  }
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
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.surfaceVariant.withValues(alpha: 0.55),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.025),
                blurRadius: 10,
                offset: const Offset(0, 3),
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
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              tx.category,
                              maxLines: 1,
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
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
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
                const SizedBox(width: 8),
                Flexible(
                  flex: 2,
                  fit: FlexFit.loose,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        isIncome
                            ? '+ ${CalculationUtils.formatCurrency(tx.amount)}'
                            : '- ${CalculationUtils.formatCurrency(tx.amount)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
                          color: isIncome
                              ? AppColors.secondary
                              : AppColors.onSurface,
                        ),
                      ),
                      Text(
                        '${tx.date.hour.toString().padLeft(2, '0')}:${tx.date.minute.toString().padLeft(2, '0')}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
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
                Expanded(
                  child: Text(
                    _isIncome ? 'Gelir Ekle' : 'Gider Ekle',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onSurface,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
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
