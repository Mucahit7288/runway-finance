import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/theme_colors.dart';
import '../../../../core/utils/calculation_utils.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/utils/sound_service.dart';
import '../../../dashboard/providers/capital_provider.dart';
import '../transaction_detail_screen.dart';
import 'wallet_manual_entry.dart';

const List<String> _baseCategoryLabels = [
  'Tümü',
  'Yemek',
  'Kira',
  'Maaş',
  'Faturalar',
  'Eğlence',
];

enum _TxTypeFilter {
  all('Tümü'),
  expense('Giderler'),
  income('Gelirler');

  final String label;
  const _TxTypeFilter(this.label);
}

enum _AmountFilter {
  all('Tümü', 0),
  over500('500₺+', 500),
  over2000('2.000₺+', 2000);

  final String label;
  final double minAmount;
  const _AmountFilter(this.label, this.minAmount);
}

bool _isIncomeTx(TransactionEntry tx) =>
    tx.category == 'Maaş' ||
    (tx.note?.toLowerCase().contains('gelir') ?? false);

bool _isImpulseTx(TransactionEntry tx) => AppDateUtils.isImpulseHour(tx.date);

/// Cüzdan İşlem Geçmişi sekmesi — arama, çoklu filtreler ve kaydırarak silme.
class WalletHistoryTab extends ConsumerStatefulWidget {
  const WalletHistoryTab({super.key});

  @override
  ConsumerState<WalletHistoryTab> createState() => _WalletHistoryTabState();
}

class _WalletHistoryTabState extends ConsumerState<WalletHistoryTab> {
  String _activeCategory = 'Tümü';
  _TxTypeFilter _typeFilter = _TxTypeFilter.all;
  _AmountFilter _amountFilter = _AmountFilter.all;
  bool _onlyImpulse = false;
  bool _showCategoryBar = false;
  String _searchQuery = '';
  final _searchCtrl = TextEditingController();
  final Set<String> _pendingDeletedIds = {};

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  bool get _hasActiveFilters =>
      _searchQuery.trim().isNotEmpty ||
      _typeFilter != _TxTypeFilter.all ||
      _activeCategory != 'Tümü' ||
      _amountFilter != _AmountFilter.all ||
      _onlyImpulse;

  void _clearAllFilters() {
    HapticFeedback.selectionClick();
    _searchCtrl.clear();
    setState(() {
      _searchQuery = '';
      _typeFilter = _TxTypeFilter.all;
      _activeCategory = 'Tümü';
      _amountFilter = _AmountFilter.all;
      _onlyImpulse = false;
      _showCategoryBar = false;
    });
  }

  List<String> _categoryOptions(List<TransactionEntry> all) {
    final labels = List<String>.from(_baseCategoryLabels);
    for (final tx in all) {
      final cat = tx.category.trim();
      if (cat.isEmpty) continue;
      final exists = labels.any(
        (l) =>
            l.toLowerCase() == cat.toLowerCase() ||
            (l == 'Faturalar' && cat.toLowerCase().contains('fatura')),
      );
      if (!exists) labels.add(cat);
    }
    return labels;
  }

  bool _matchesFilters(TransactionEntry t) {
    if (_pendingDeletedIds.contains(t.id)) return false;

    final isIncome = _isIncomeTx(t);
    if (_typeFilter == _TxTypeFilter.income && !isIncome) return false;
    if (_typeFilter == _TxTypeFilter.expense && isIncome) return false;

    if (_activeCategory != 'Tümü') {
      final catLower = t.category.toLowerCase();
      final filterLower = _activeCategory.toLowerCase();
      final isFaturaMatch =
          _activeCategory == 'Faturalar' && catLower.contains('fatura');
      if (!isFaturaMatch && !catLower.contains(filterLower)) {
        return false;
      }
    }

    if (t.amount < _amountFilter.minAmount) return false;
    if (_onlyImpulse && !_isImpulseTx(t)) return false;

    final q = _searchQuery.trim().toLowerCase();
    if (q.isNotEmpty) {
      final matchCat = t.category.toLowerCase().contains(q);
      final matchNote = (t.note ?? '').toLowerCase().contains(q);
      final matchAmount = t.amount.toStringAsFixed(2).contains(q);
      if (!matchCat && !matchNote && !matchAmount) return false;
    }

    return true;
  }

  void _handleDelete(TransactionEntry tx) {
    setState(() => _pendingDeletedIds.add(tx.id));
    HapticFeedback.mediumImpact();
    AppSoundService.instance.play(UiSound.delete);
    ref.read(capitalProvider.notifier).deleteTransaction(tx.id);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('İşlem silindi'),
          duration: Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(capitalProvider);
    final all = state.recentTransactions;
    final categoryLabels = _categoryOptions(all);
    final filtered = all.where(_matchesFilters).toList();
    final grouped = _groupByDate(filtered);

    return Column(
      children: [
        _SearchBar(
          controller: _searchCtrl,
          hasQuery: _searchQuery.isNotEmpty,
          showCategoryBar: _showCategoryBar,
          hasCategoryFilter: _activeCategory != 'Tümü',
          onChanged: (v) => setState(() => _searchQuery = v),
          onClear: () {
            _searchCtrl.clear();
            setState(() => _searchQuery = '');
          },
          onToggleCategories: () {
            HapticFeedback.selectionClick();
            setState(() => _showCategoryBar = !_showCategoryBar);
          },
        ),
        _TypeSegmentedBar(
          activeType: _typeFilter,
          onChanged: (t) => setState(() => _typeFilter = t),
        ),
        _QuickAndImpulseBar(
          amountFilter: _amountFilter,
          onlyImpulse: _onlyImpulse,
          onAmountChanged: (a) => setState(() => _amountFilter = a),
          onImpulseToggle: () => setState(() => _onlyImpulse = !_onlyImpulse),
        ),
        if (_showCategoryBar || _activeCategory != 'Tümü')
          _CategoryFilterBar(
            labels: categoryLabels,
            activeFilter: _activeCategory,
            onFilterChanged: (f) => setState(() => _activeCategory = f),
          ),
        Expanded(
          child: filtered.isEmpty
              ? _buildEmptyState(hasActiveFilters: _hasActiveFilters)
              : ListView(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 88),
                  children: grouped.entries.map((entry) {
                    return _DateGroup(
                      label: entry.key,
                      transactions: entry.value,
                      onDeleteTransaction: _handleDelete,
                    );
                  }).toList(),
                ),
        ),
      ],
    );
  }

  Widget _buildEmptyState({required bool hasActiveFilters}) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: context.isDark
                          ? context.surfaceMidColor
                          : AppColors.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Icon(
                      hasActiveFilters
                          ? Icons.filter_list_off_rounded
                          : Icons.receipt_long_outlined,
                      size: 36,
                      color: context.textMuted,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    hasActiveFilters
                        ? 'Filtreye uygun işlem bulunamadı'
                        : 'İşlem bulunamadı',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: context.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    hasActiveFilters
                        ? 'Arama veya aktif filtreleri sıfırlayarak\ntüm işlemleri tekrar görebilirsin.'
                        : 'Sağ alttaki + butonuyla\nharcama veya gelir ekleyebilirsin.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: context.textMuted,
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                  if (hasActiveFilters) ...[
                    const SizedBox(height: 16),
                    FilledButton.tonalIcon(
                      onPressed: _clearAllFilters,
                      style: FilledButton.styleFrom(
                        backgroundColor: context.primaryButtonBg,
                        foregroundColor: context.primaryButtonFg,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: const Text(
                        'Filtreleri Temizle',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Map<String, List<TransactionEntry>> _groupByDate(
    List<TransactionEntry> transactions,
  ) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    const monthNames = [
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

    final result = <String, List<TransactionEntry>>{};
    for (final t in transactions) {
      final d = DateTime(t.date.year, t.date.month, t.date.day);
      final String label;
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

class _SearchBar extends StatelessWidget {
  final TextEditingController controller;
  final bool hasQuery;
  final bool showCategoryBar;
  final bool hasCategoryFilter;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final VoidCallback onToggleCategories;

  const _SearchBar({
    required this.controller,
    required this.hasQuery,
    required this.showCategoryBar,
    required this.hasCategoryFilter,
    required this.onChanged,
    required this.onClear,
    required this.onToggleCategories,
  });

  @override
  Widget build(BuildContext context) {
    final isFilterHighlighted = showCategoryBar || hasCategoryFilter;

    return Container(
      color: context.bgColor,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 6),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              style: TextStyle(color: context.textPrimary, fontSize: 14),
              onChanged: onChanged,
              decoration: InputDecoration(
                hintText: 'İşlem ara...',
                hintStyle: TextStyle(
                  color: context.textMuted,
                  fontSize: 14,
                ),
                prefixIcon: Icon(
                  Icons.search,
                  color: context.textMuted,
                  size: 20,
                ),
                suffixIcon: hasQuery
                    ? IconButton(
                        tooltip: 'Aramayı temizle',
                        icon: Icon(
                          Icons.close,
                          color: context.textMuted,
                          size: 18,
                        ),
                        onPressed: onClear,
                      )
                    : null,
                filled: true,
                fillColor: context.surfaceLowColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                isDense: true,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            decoration: BoxDecoration(
              color: context.surfaceLowColor,
              borderRadius: BorderRadius.circular(12),
              border: isFilterHighlighted
                  ? Border.all(
                      color: hasCategoryFilter
                          ? context.accentGreen.withValues(alpha: 0.55)
                          : context.borderSubtle,
                    )
                  : null,
            ),
            child: IconButton(
              tooltip: 'Kategori Filtreleri',
              onPressed: onToggleCategories,
              icon: Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(
                    Icons.tune_rounded,
                    size: 20,
                    color: isFilterHighlighted
                        ? context.textPrimary
                        : context.textMuted,
                  ),
                  if (hasCategoryFilter)
                    Positioned(
                      top: -2,
                      right: -2,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: context.accentGreen,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: context.surfaceLowColor,
                            width: 1.5,
                          ),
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
}

class _TypeSegmentedBar extends StatelessWidget {
  final _TxTypeFilter activeType;
  final ValueChanged<_TxTypeFilter> onChanged;

  const _TypeSegmentedBar({
    required this.activeType,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: context.bgColor,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: context.surfaceLowColor,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: _TxTypeFilter.values.map((type) {
            final isActive = type == activeType;
            return Expanded(
              child: Semantics(
                button: true,
                selected: isActive,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => onChanged(type),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 44),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.symmetric(
                          vertical: 6,
                          horizontal: 6,
                        ),
                        decoration: BoxDecoration(
                          color: isActive
                              ? context.cardColor
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: isActive
                              ? [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.05),
                                    blurRadius: 4,
                                    offset: const Offset(0, 1),
                                  ),
                                ]
                              : null,
                        ),
                        child: Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              type.label,
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: isActive
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                color: isActive
                                    ? context.textPrimary
                                    : context.textMuted,
                              ),
                            ),
                          ),
                        ),
                      ),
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

class _CategoryFilterBar extends StatelessWidget {
  final List<String> labels;
  final String activeFilter;
  final ValueChanged<String> onFilterChanged;

  const _CategoryFilterBar({
    required this.labels,
    required this.activeFilter,
    required this.onFilterChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: context.bgColor,
      padding: const EdgeInsets.fromLTRB(20, 2, 0, 6),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: labels.map((label) {
            final isActive = label == activeFilter;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _PillChip(
                label: label,
                isActive: isActive,
                onTap: () => onFilterChanged(label),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

class _QuickAndImpulseBar extends StatelessWidget {
  final _AmountFilter amountFilter;
  final bool onlyImpulse;
  final ValueChanged<_AmountFilter> onAmountChanged;
  final VoidCallback onImpulseToggle;

  const _QuickAndImpulseBar({
    required this.amountFilter,
    required this.onlyImpulse,
    required this.onAmountChanged,
    required this.onImpulseToggle,
  });

  static const List<_AmountFilter> _quickAmountFilters = [
    _AmountFilter.over500,
    _AmountFilter.over2000,
  ];

  @override
  Widget build(BuildContext context) {
    final impulseBg = context.isDark
        ? context.accentRed.withValues(alpha: 0.18)
        : AppColors.errorContainer;

    return Container(
      color: context.bgColor,
      padding: const EdgeInsets.fromLTRB(20, 0, 12, 10),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            ..._quickAmountFilters.map((filter) {
              final isActive = filter == amountFilter;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: _PillChip(
                  label: filter.label,
                  isActive: isActive,
                  onTap: () => onAmountChanged(
                    isActive ? _AmountFilter.all : filter,
                  ),
                ),
              );
            }),
            Container(
              width: 1,
              height: 18,
              margin: const EdgeInsets.only(right: 8),
              color: context.borderSubtle.withValues(alpha: 0.7),
            ),
            _PillChip(
              label: 'Dürtüsel',
              icon: Icons.nightlight_round,
              isActive: onlyImpulse,
              activeBackgroundColor: impulseBg,
              activeTextColor: context.accentRed,
              onTap: onImpulseToggle,
            ),
          ],
        ),
      ),
    );
  }
}

class _PillChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool isActive;
  final Color? activeBackgroundColor;
  final Color? activeTextColor;
  final VoidCallback onTap;

  const _PillChip({
    required this.label,
    this.icon,
    required this.isActive,
    required this.onTap,
    this.activeBackgroundColor,
    this.activeTextColor,
  });

  @override
  Widget build(BuildContext context) {
    final inactiveBg = context.isDark
        ? context.surfaceMidColor
        : AppColors.surfaceContainerHigh;
    final bgColor = isActive
        ? (activeBackgroundColor ?? context.primaryButtonBg)
        : inactiveBg;
    final fgColor = isActive
        ? (activeTextColor ?? context.primaryButtonFg)
        : context.textMuted;

    return Semantics(
      button: true,
      selected: isActive,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(9999),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding:
                    const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(9999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 14, color: fgColor),
                      const SizedBox(width: 5),
                    ],
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: fgColor,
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
  }
}

class _DateGroup extends StatelessWidget {
  final String label;
  final List<TransactionEntry> transactions;
  final ValueChanged<TransactionEntry> onDeleteTransaction;

  const _DateGroup({
    required this.label,
    required this.transactions,
    required this.onDeleteTransaction,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor =
        context.isDark ? context.borderSubtle : AppColors.surfaceVariant;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: context.textMuted,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: context.cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: borderColor.withValues(alpha: 0.55),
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
              return _TransactionTile(
                tx: tx,
                isLast: isLast,
                onDismissed: () => onDeleteTransaction(tx),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

class _TransactionTile extends StatelessWidget {
  final TransactionEntry tx;
  final bool isLast;
  final VoidCallback onDismissed;

  const _TransactionTile({
    required this.tx,
    required this.isLast,
    required this.onDismissed,
  });

  @override
  Widget build(BuildContext context) {
    final option = walletCategoryOptionFor(tx.category);
    final isIncome = _isIncomeTx(tx);
    final isImpulse = _isImpulseTx(tx);
    final incomeBg = context.isDark
        ? context.accentGreen.withValues(alpha: 0.18)
        : AppColors.secondaryFixed;
    final impulseBg = context.isDark
        ? context.accentRed.withValues(alpha: 0.18)
        : AppColors.errorContainer;
    final dividerColor =
        context.isDark ? context.borderSubtle : AppColors.surfaceVariant;

    return Semantics(
      customSemanticsActions: {
        const CustomSemanticsAction(label: 'İşlemi sil'): onDismissed,
      },
      child: Dismissible(
        key: ValueKey('hist_${tx.id}'),
        direction: DismissDirection.endToStart,
        background: Container(
          color: AppColors.error,
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Sil',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(width: 6),
              Icon(Icons.delete_outline, color: Colors.white, size: 20),
            ],
          ),
        ),
        onDismissed: (_) => onDismissed(),
        child: InkWell(
          onTap: () => _showDetail(context),
          child: Column(
            children: [
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: isIncome ? incomeBg : context.surfaceMidColor,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        option.icon,
                        size: 20,
                        color:
                            isIncome ? context.accentGreen : context.textMuted,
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
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                    color: context.textPrimary,
                                  ),
                                ),
                              ),
                              if (isImpulse) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 5,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: impulseBg,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.nightlight_round,
                                        size: 14,
                                        color: context.accentRed,
                                      ),
                                      const SizedBox(width: 3),
                                      Text(
                                        'Dürtüsel',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 9,
                                          color: context.accentRed,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                          Text(
                            tx.note?.isNotEmpty == true
                                ? tx.note!
                                : option.emoji,
                            style: TextStyle(
                              fontSize: 12,
                              color: context.textMuted,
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
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ],
                              color: isIncome
                                  ? context.accentGreen
                                  : context.textPrimary,
                            ),
                          ),
                          Text(
                            '${tx.date.hour.toString().padLeft(2, '0')}:${tx.date.minute.toString().padLeft(2, '0')}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              color: context.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (!isLast)
                Divider(
                  height: 1,
                  indent: 68,
                  color: dividerColor,
                ),
            ],
          ),
        ),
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
