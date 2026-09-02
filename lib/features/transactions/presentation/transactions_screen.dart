import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/calculation_utils.dart';
import '../../dashboard/providers/capital_provider.dart';

// ─────────────────────────────────────────────────────────
//  Kategori verileri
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

// Filtre chip'leri
const _filterLabels = ['Tümü', 'Yemek', 'Kira', 'Maaş', 'Faturalar', 'Eğlence'];

// ═══════════════════════════════════════════════════════════
//  ANA EKRAN
// ═══════════════════════════════════════════════════════════
class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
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

    // Filtrele
    final filtered = all.where((t) {
      final matchFilter = _activeFilter == 'Tümü' ||
          t.category.toLowerCase().contains(_activeFilter.toLowerCase());
      final matchSearch = _searchQuery.isEmpty ||
          t.category.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          (t.note ?? '').toLowerCase().contains(_searchQuery.toLowerCase());
      return matchFilter && matchSearch;
    }).toList();

    // Tarihe göre grupla
    final grouped = _groupByDate(filtered);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(context),
      body: SafeArea(
        child: Column(
          children: [
            // ── Arama satırı (arama açıkken) ──────────────
            if (_isSearching) _buildSearchBar(),

            // ── Filtre Chip'leri ──────────────────────────
            _FilterBar(
              activeFilter: _activeFilter,
              onFilterChanged: (f) => setState(() => _activeFilter = f),
            ),

            // ── Liste ─────────────────────────────────────
            Expanded(
              child: filtered.isEmpty
                  ? _buildEmptyState()
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
                      children: grouped.entries.map((entry) {
                        return _DateGroup(
                          label: entry.key,
                          transactions: entry.value,
                        );
                      }).toList(),
                    ),
            ),
          ],
        ),
      ),

      // ── FAB: Harcama Ekle ────────────────────────────────
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddSheet(context),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: const Icon(Icons.add, size: 28),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: AppColors.surface.withValues(alpha: 0.95),
      elevation: 0,
      scrolledUnderElevation: 1,
      shadowColor: AppColors.outlineVariant.withValues(alpha: 0.3),
      titleSpacing: 20,
      title: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.surfaceContainerHigh,
              border: Border.all(color: AppColors.outlineVariant, width: 1),
            ),
            child: const Icon(
              Icons.person,
              size: 18,
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: 8),
          const Text(
            'İşlem Geçmişi',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
      actions: [
        // Arama / Fiş okut
        IconButton(
          icon: Icon(
            _isSearching ? Icons.close : Icons.search,
            color: AppColors.onSurfaceVariant,
          ),
          onPressed: () {
            setState(() {
              _isSearching = !_isSearching;
              if (!_isSearching) {
                _searchQuery = '';
                _searchCtrl.clear();
              }
            });
          },
        ),
        IconButton(
          icon: const Icon(Icons.document_scanner_outlined),
          color: AppColors.onSurfaceVariant,
          tooltip: 'Fiş Okut (OCR)',
          onPressed: () => _showOcrSheet(context),
        ),
      ],
    );
  }

  Widget _buildSearchBar() {
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
      child: TextField(
        controller: _searchCtrl,
        autofocus: true,
        style: const TextStyle(color: AppColors.onSurface, fontSize: 15),
        onChanged: (v) => setState(() => _searchQuery = v),
        decoration: InputDecoration(
          hintText: 'İşlem ara...',
          hintStyle: const TextStyle(color: AppColors.onSurfaceVariant),
          prefixIcon: const Icon(Icons.search, color: AppColors.onSurfaceVariant),
          filled: true,
          fillColor: AppColors.surfaceContainer,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(vertical: 10),
        ),
      ),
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
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.surfaceContainer,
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

  // Tarihe göre gruplama
  Map<String, List<TransactionEntry>> _groupByDate(
    List<TransactionEntry> transactions,
  ) {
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

  void _showAddSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const _ManualExpenseForm(),
    );
  }

  void _showOcrSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const _OcrSimulationSheet(),
    );
  }
}

// ─────────────────────────────────────────────────────────
//  Filtre Bar
// ─────────────────────────────────────────────────────────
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
      padding: const EdgeInsets.fromLTRB(20, 8, 0, 12),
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
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: isActive
                        ? AppColors.secondaryContainer
                        : AppColors.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(9999),
                    border: isActive
                        ? null
                        : Border.all(color: AppColors.outlineVariant),
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                      color: isActive
                          ? AppColors.onSecondaryContainer
                          : AppColors.onSurfaceVariant,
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

// ─────────────────────────────────────────────────────────
//  Tarih Grubu
// ─────────────────────────────────────────────────────────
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
            border: Border.all(color: AppColors.surfaceVariant),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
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

// ─────────────────────────────────────────────────────────
//  İşlem Satırı
// ─────────────────────────────────────────────────────────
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
    final iconBg = isIncome
        ? AppColors.secondary.withValues(alpha: 0.1)
        : AppColors.secondaryContainer.withValues(alpha: 0.2);
    final iconColor =
        isIncome ? AppColors.secondary : AppColors.secondary;

    return InkWell(
      onTap: () => _showDetail(context),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                // İkon dairesi
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: iconBg,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(option.icon, size: 20, color: iconColor),
                ),
                const SizedBox(width: 14),

                // İsim + not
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
                                fontSize: 15,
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
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.warning.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                '⚠️ Dürtüsel',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: AppColors.warning,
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
                          fontSize: 13,
                          color: AppColors.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),

                // Tutar + saat
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      isIncome
                          ? '+ ${CalculationUtils.formatCurrency(tx.amount)}'
                          : '- ${CalculationUtils.formatCurrency(tx.amount)}',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: isIncome ? AppColors.secondary : AppColors.error,
                      ),
                    ),
                    Text(
                      '${tx.date.hour.toString().padLeft(2, '0')}:${tx.date.minute.toString().padLeft(2, '0')}',
                      style: const TextStyle(
                        fontSize: 12,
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
              indent: 70,
              color: AppColors.surfaceVariant,
            ),
        ],
      ),
    );
  }

  void _showDetail(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _TxDetailSheet(tx: tx),
    );
  }
}

// ─────────────────────────────────────────────────────────
//  İşlem Detay Sheet
// ─────────────────────────────────────────────────────────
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
            // Drag handle
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            // İkon
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: isIncome
                    ? AppColors.secondary.withValues(alpha: 0.1)
                    : AppColors.secondaryContainer.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(option.icon, size: 30, color: AppColors.secondary),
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
                color: isIncome ? AppColors.secondary : AppColors.error,
              ),
            ),
            const SizedBox(height: 20),
            Divider(color: AppColors.surfaceVariant),
            const SizedBox(height: 12),
            _detailRow('Tarih',
                '${tx.date.day.toString().padLeft(2, '0')}.${tx.date.month.toString().padLeft(2, '0')}.${tx.date.year}'),
            _detailRow('Saat',
                '${tx.date.hour.toString().padLeft(2, '0')}:${tx.date.minute.toString().padLeft(2, '0')}'),
            if (tx.note?.isNotEmpty == true) _detailRow('Not', tx.note!),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  side: BorderSide(color: AppColors.outlineVariant),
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

// ═══════════════════════════════════════════════════════════
//  MANUEL HARCAMA FORMU (Bottom Sheet)
// ═══════════════════════════════════════════════════════════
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
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Drag handle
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

            // Başlık + tip toggle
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
                // Gelir/Gider toggle
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainer,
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

            // Tutar alanı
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
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              autofocus: true,
              style: const TextStyle(
                color: AppColors.onSurface,
                fontSize: 24,
                fontWeight: FontWeight.w700,
              ),
              decoration: InputDecoration(
                hintText: '0.00',
                hintStyle: const TextStyle(color: AppColors.onSurfaceVariant),
                prefixText: '₺ ',
                prefixStyle: const TextStyle(
                  color: AppColors.onSurface,
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                ),
                filled: true,
                fillColor: AppColors.surfaceContainerLow,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.outlineVariant),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.outlineVariant),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: _isIncome ? AppColors.secondary : AppColors.error,
                    width: 2,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Kategori seçimi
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
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.secondaryContainer
                          : AppColors.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(9999),
                      border: selected
                          ? null
                          : Border.all(color: AppColors.outlineVariant),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(cat.emoji, style: const TextStyle(fontSize: 14)),
                        const SizedBox(width: 4),
                        Text(
                          cat.name,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: selected
                                ? AppColors.onSecondaryContainer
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

            // Not alanı
            const Text(
              'Açıklama (Opsiyonel)',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _noteCtrl,
              style: const TextStyle(color: AppColors.onSurface, fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Bir not ekle...',
                hintStyle:
                    const TextStyle(color: AppColors.onSurfaceVariant),
                filled: true,
                fillColor: AppColors.surfaceContainerLow,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.outlineVariant),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.outlineVariant),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: AppColors.secondary,
                    width: 2,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Kaydet butonu
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor:
                      _isIncome ? AppColors.secondary : AppColors.error,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _onSave,
                child: Text(
                  _isIncome ? 'Geliri Kaydet' : 'Gideri Kaydet',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _onSave() {
    final raw = _amountCtrl.text.replaceAll(',', '.');
    final amount = double.tryParse(raw);
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen geçerli bir tutar girin.')),
      );
      return;
    }

    final notifier = ref.read(capitalProvider.notifier);

    if (_isIncome) {
      notifier.addCapitalInflow(amount);
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            '+ ${CalculationUtils.formatCurrency(amount)} gelir eklendi!',
          ),
          backgroundColor: AppColors.secondary,
        ),
      );
    } else {
      notifier.addManualExpense(
        category: _selectedCategory,
        amount: amount,
        note: _noteCtrl.text.isEmpty ? null : _noteCtrl.text,
      );
      final option = _optionFor(_selectedCategory);
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            '${option.emoji} $_selectedCategory – '
            '${CalculationUtils.formatCurrency(amount)} eklendi!',
          ),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }
}

// Toggle butonu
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
        duration: const Duration(milliseconds: 150),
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

// ═══════════════════════════════════════════════════════════
//  FİŞ OKUT – OCR SİMÜLASYON
// ═══════════════════════════════════════════════════════════
class _OcrSimulationSheet extends ConsumerStatefulWidget {
  const _OcrSimulationSheet();

  @override
  ConsumerState<_OcrSimulationSheet> createState() =>
      _OcrSimulationSheetState();
}

class _OcrSimulationSheetState extends ConsumerState<_OcrSimulationSheet>
    with SingleTickerProviderStateMixin {
  bool _scanning = true;

  static const double _ocrAmount = 485.50;
  static const String _ocrCategory = 'Alışveriş';
  static const String _ocrStore = 'Migros';

  late AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    Future.delayed(const Duration(milliseconds: 2500), () {
      if (mounted) setState(() => _scanning = false);
    });
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
            const Text(
              'Fiş Tarama (OCR)',
              style: TextStyle(
                color: AppColors.onSurface,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 24),

            if (_scanning) ...[
              FadeTransition(
                opacity: _pulseCtrl,
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: AppColors.secondaryContainer.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Icon(
                    Icons.document_scanner,
                    size: 36,
                    color: AppColors.secondary,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Fiş taranıyor…',
                style: TextStyle(
                  color: AppColors.onSurfaceVariant,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 8),
              const SizedBox(
                width: 120,
                child: LinearProgressIndicator(
                  color: AppColors.secondary,
                  backgroundColor: AppColors.surfaceContainer,
                ),
              ),
              const SizedBox(height: 24),
            ] else ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.secondary.withValues(alpha: 0.3),
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: AppColors.secondary.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.check_circle_outline,
                            color: AppColors.secondary,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'Fiş Başarıyla Okundu',
                          style: TextStyle(
                            color: AppColors.secondary,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                    Divider(color: AppColors.outlineVariant, height: 24),
                    _ocrRow('Mağaza', _ocrStore),
                    const SizedBox(height: 10),
                    _ocrRow('Kategori',
                        '${_optionFor(_ocrCategory).emoji} $_ocrCategory'),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Toplam Tutar',
                          style: TextStyle(
                            color: AppColors.onSurfaceVariant,
                            fontSize: 13,
                          ),
                        ),
                        Text(
                          CalculationUtils.formatCurrency(_ocrAmount),
                          style: const TextStyle(
                            color: AppColors.onSurface,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: const BorderSide(color: AppColors.outlineVariant),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () => Navigator.pop(context),
                      child: const Text('İptal'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.secondary,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.check, size: 18),
                      label: const Text(
                        'Onayla ve Ekle',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      onPressed: _onConfirmOcr,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _ocrRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.onSurfaceVariant,
            fontSize: 13,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: AppColors.onSurface,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  void _onConfirmOcr() {
    ref.read(capitalProvider.notifier).addManualExpense(
          category: _ocrCategory,
          amount: _ocrAmount,
          note: 'OCR ile tarandı – $_ocrStore',
        );

    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          '${_optionFor(_ocrCategory).emoji} $_ocrCategory – '
          '${CalculationUtils.formatCurrency(_ocrAmount)} eklendi!',
        ),
        backgroundColor: AppColors.secondary,
      ),
    );
  }
}
