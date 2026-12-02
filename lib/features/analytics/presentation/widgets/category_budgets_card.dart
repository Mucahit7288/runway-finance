import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/theme_colors.dart';
import '../../../../core/utils/calculation_utils.dart';
import '../../providers/category_budget_provider.dart';

/// Aylık kategori bazlı bütçe limitleri ve aşım uyarı kartı.
class CategoryBudgetsCard extends ConsumerWidget {
  const CategoryBudgetsCard({super.key});

  static const List<String> _presetCategories = [
    'Market & Gıda',
    'Yemek',
    'Fatura & Hizmet',
    'Ulaşım & Yakıt',
    'Eğlence & Sosyal',
    'Giyim & Moda',
    'Sağlık & Bakım',
  ];

  static const List<({String label, double amount})> _quickAmounts = [
    (label: '1.000 ₺', amount: 1000),
    (label: '2.500 ₺', amount: 2500),
    (label: '5.000 ₺', amount: 5000),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final budgets = ref.watch(categoryBudgetsProvider);
    final statuses = ref.watch(categoryBudgetStatusesProvider);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(12),
        border: context.isDark ? Border.all(color: context.borderSubtle) : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Kategori Bütçeleri',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: context.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'AYLIK LİMİT & AŞIM TAKİBİ',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                        color: context.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (statuses.isNotEmpty) ...[
                const SizedBox(width: 8),
                Flexible(
                  flex: 0,
                  child: TextButton.icon(
                    onPressed: () => _openLimitSheet(
                      context,
                      ref,
                      existingBudgets: budgets,
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: context.textPrimary,
                      backgroundColor: context.isDark
                          ? context.surfaceMidColor
                          : AppColors.surfaceContainerLow,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      minimumSize: const Size(0, 36),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text(
                      'Limit Ekle',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),
          if (statuses.isEmpty)
            _EmptyCategoryBudgetsState(
              onCreatePressed: () => _openLimitSheet(
                context,
                ref,
                existingBudgets: budgets,
              ),
            )
          else
            Column(
              children: [
                for (int i = 0; i < statuses.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  _CategoryBudgetRow(
                    status: statuses[i],
                    onTap: () => _openLimitSheet(
                      context,
                      ref,
                      existingBudgets: budgets,
                      editingStatus: statuses[i],
                    ),
                  ),
                ],
              ],
            ),
        ],
      ),
    );
  }

  Future<void> _openLimitSheet(
    BuildContext context,
    WidgetRef ref, {
    required Map<String, double> existingBudgets,
    CategoryBudgetStatus? editingStatus,
  }) {
    final defaultCategory = editingStatus?.category ??
        _presetCategories.firstWhere(
          (cat) => !existingBudgets.containsKey(cat),
          orElse: () => _presetCategories.first,
        );

    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.92,
      ),
      backgroundColor: context.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return _CategoryLimitEditorSheet(
          presetCategories: _presetCategories,
          quickAmounts: _quickAmounts,
          initialCategory: defaultCategory,
          initialLimit: editingStatus?.limit,
          editingCategory: editingStatus?.category,
          onSave: (category, limit) async {
            final notifier = ref.read(categoryBudgetsProvider.notifier);
            final oldCategory = editingStatus?.category;
            if (oldCategory != null && oldCategory != category) {
              await notifier.removeLimit(oldCategory);
            }
            await notifier.setLimit(category, limit);
          },
          onRemove: editingStatus == null
              ? null
              : () async {
                  await ref
                      .read(categoryBudgetsProvider.notifier)
                      .removeLimit(editingStatus.category);
                },
        );
      },
    );
  }
}

class _EmptyCategoryBudgetsState extends StatelessWidget {
  final VoidCallback onCreatePressed;

  const _EmptyCategoryBudgetsState({required this.onCreatePressed});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.isDark
            ? context.surfaceLowColor
            : AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: context.borderSubtle.withValues(alpha: 0.6),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: context.accentGreen.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.track_changes_outlined,
                  size: 19,
                  color: context.accentGreen,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Harcama kategorilerine aylık üst sınır belirleyip aşım riskini önceden yakala.',
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: context.textMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: onCreatePressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: context.primaryButtonBg,
                foregroundColor: context.primaryButtonFg,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 11,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              icon: const Icon(Icons.add, size: 18),
              label: const Text(
                'İlk Limiti Belirle',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryBudgetRow extends StatelessWidget {
  final CategoryBudgetStatus status;
  final VoidCallback onTap;

  const _CategoryBudgetRow({
    required this.status,
    required this.onTap,
  });

  Color _accentColor(BuildContext context) {
    switch (status.level) {
      case CategoryBudgetLevel.ok:
        return context.accentGreen;
      case CategoryBudgetLevel.warning:
        return AppColors.warning;
      case CategoryBudgetLevel.exceeded:
        return context.accentRed;
    }
  }

  Color _badgeTextColor(BuildContext context) {
    switch (status.level) {
      case CategoryBudgetLevel.ok:
        return context.isDark
            ? context.accentGreen
            : AppColors.onSecondaryContainer;
      case CategoryBudgetLevel.warning:
        return context.isDark
            ? AppColors.warning
            : AppColors.onWarningContainer;
      case CategoryBudgetLevel.exceeded:
        return context.accentRed;
    }
  }

  Color _badgeBgColor(BuildContext context) {
    switch (status.level) {
      case CategoryBudgetLevel.ok:
        return context.isDark
            ? context.accentGreen.withValues(alpha: 0.18)
            : AppColors.secondaryFixed.withValues(alpha: 0.45);
      case CategoryBudgetLevel.warning:
        return AppColors.warning.withValues(alpha: 0.16);
      case CategoryBudgetLevel.exceeded:
        return context.isDark
            ? context.accentRed.withValues(alpha: 0.18)
            : AppColors.errorContainer;
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = _accentColor(context);
    final pct = (status.ratio * 100).round();
    final badgeText = status.level == CategoryBudgetLevel.exceeded
        ? 'LİMİT AŞILDI'
        : '%$pct';
    final progressValue = status.ratio.clamp(0.0, 1.0).toDouble();
    final remainingText = status.remaining >= 0
        ? 'Kalan ${CalculationUtils.formatCurrency(status.remaining)}'
        : '${CalculationUtils.formatCurrency(status.remaining.abs())} aşım';

    return Material(
      color: context.isDark
          ? context.surfaceLowColor
          : AppColors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      status.category,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: context.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    flex: 0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: _badgeBgColor(context),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        badgeText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: _badgeTextColor(context),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0, end: progressValue),
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) {
                    return LinearProgressIndicator(
                      value: value,
                      minHeight: 8,
                      backgroundColor: context.isDark
                          ? context.surfaceMidColor
                          : AppColors.surfaceContainer,
                      valueColor: AlwaysStoppedAnimation<Color>(accent),
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${CalculationUtils.formatCurrency(status.spent)} / ${CalculationUtils.formatCurrency(status.limit)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: context.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    flex: 0,
                    child: Text(
                      remainingText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: status.level == CategoryBudgetLevel.exceeded
                            ? context.accentRed
                            : context.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryLimitEditorSheet extends StatefulWidget {
  final List<String> presetCategories;
  final List<({String label, double amount})> quickAmounts;
  final String initialCategory;
  final double? initialLimit;
  final String? editingCategory;
  final Future<void> Function(String category, double limit) onSave;
  final Future<void> Function()? onRemove;

  const _CategoryLimitEditorSheet({
    required this.presetCategories,
    required this.quickAmounts,
    required this.initialCategory,
    required this.initialLimit,
    required this.editingCategory,
    required this.onSave,
    required this.onRemove,
  });

  @override
  State<_CategoryLimitEditorSheet> createState() =>
      _CategoryLimitEditorSheetState();
}

class _CategoryLimitEditorSheetState extends State<_CategoryLimitEditorSheet> {
  late final TextEditingController _categoryCtrl;
  late final TextEditingController _amountCtrl;
  String? _errorText;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _categoryCtrl = TextEditingController(text: widget.initialCategory);
    _amountCtrl = TextEditingController(
      text: widget.initialLimit != null
          ? _formatInitialAmount(widget.initialLimit!)
          : '',
    );
  }

  @override
  void dispose() {
    _categoryCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  String _formatInitialAmount(double amount) {
    if (amount == amount.roundToDouble()) {
      return amount.toStringAsFixed(0);
    }
    return amount.toStringAsFixed(2).replaceAll('.', ',');
  }

  double? _parseAmount(String raw) {
    var cleaned = raw.replaceAll('₺', '').replaceAll(RegExp(r'\s+'), '');
    if (cleaned.isEmpty) return null;

    if (cleaned.contains('.') && cleaned.contains(',')) {
      cleaned = cleaned.replaceAll('.', '').replaceAll(',', '.');
    } else if (cleaned.contains(',')) {
      cleaned = cleaned.replaceAll(',', '.');
    } else if (RegExp(r'^\d{1,3}(\.\d{3})+$').hasMatch(cleaned)) {
      cleaned = cleaned.replaceAll('.', '');
    }

    return double.tryParse(cleaned);
  }

  Future<void> _handleSave() async {
    if (_isSaving) return;
    final category = _categoryCtrl.text.trim();
    final amount = _parseAmount(_amountCtrl.text);

    if (category.isEmpty) {
      setState(() => _errorText = 'Lütfen bir kategori seçin veya yazın.');
      return;
    }
    if (amount == null || !amount.isFinite || amount <= 0) {
      setState(() => _errorText = 'Lütfen geçerli bir aylık limit girin.');
      return;
    }

    setState(() {
      _errorText = null;
      _isSaving = true;
    });

    await widget.onSave(category, amount);
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _handleRemove() async {
    if (_isSaving || widget.onRemove == null) return;
    setState(() => _isSaving = true);
    await widget.onRemove!.call();
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentCategory = _categoryCtrl.text.trim();

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 12,
          bottom: 16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: context.borderSubtle,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              widget.editingCategory != null
                  ? 'Kategori Limitini Düzenle'
                  : 'Kategori Limiti Belirle',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: context.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Kategori',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: context.textMuted,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: widget.presetCategories.map((cat) {
                final selected =
                    currentCategory.toLowerCase() == cat.toLowerCase();
                return _CompactSheetChip(
                  label: cat,
                  selected: selected,
                  onTap: () {
                    setState(() {
                      _categoryCtrl.text = cat;
                      _errorText = null;
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _categoryCtrl,
              textInputAction: TextInputAction.next,
              style: TextStyle(color: context.textPrimary, fontSize: 14),
              decoration: InputDecoration(
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                labelText: 'Kategori adı veya özel kategori',
                labelStyle: TextStyle(color: context.textMuted, fontSize: 12),
                filled: true,
                fillColor: context.isDark
                    ? context.surfaceLowColor
                    : AppColors.surfaceContainerLow,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: context.borderSubtle),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: context.borderSubtle),
                ),
              ),
              onChanged: (_) => setState(() => _errorText = null),
            ),
            const SizedBox(height: 10),
            Text(
              'Aylık Limit (₺)',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: context.textMuted,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: widget.quickAmounts.map((preset) {
                return _CompactSheetChip(
                  label: preset.label,
                  selected: false,
                  onTap: () {
                    setState(() {
                      _amountCtrl.text = preset.amount.toStringAsFixed(0);
                      _errorText = null;
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _amountCtrl,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              style: TextStyle(
                color: context.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
              decoration: InputDecoration(
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                hintText: 'Örn: 2500',
                hintStyle: TextStyle(color: context.textMuted),
                suffixText: '₺',
                suffixStyle: TextStyle(
                  color: context.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
                filled: true,
                fillColor: context.isDark
                    ? context.surfaceLowColor
                    : AppColors.surfaceContainerLow,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: context.borderSubtle),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: context.borderSubtle),
                ),
              ),
              onChanged: (_) => setState(() => _errorText = null),
            ),
            if (_errorText != null) ...[
              const SizedBox(height: 8),
              Text(
                _errorText!,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: context.accentRed,
                ),
              ),
            ],
            const SizedBox(height: 12),
            if (widget.onRemove != null)
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _isSaving ? null : _handleRemove,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: context.accentRed,
                        side: BorderSide(
                          color: context.accentRed.withValues(alpha: 0.45),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Limiti Kaldır',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isSaving ? null : _handleSave,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: context.primaryButtonBg,
                        foregroundColor: context.primaryButtonFg,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Kaydet',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                ],
              )
            else
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _handleSave,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: context.primaryButtonBg,
                    foregroundColor: context.primaryButtonFg,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Kaydet',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CompactSheetChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _CompactSheetChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? context.primaryButtonBg
          : (context.isDark
              ? context.surfaceMidColor
              : AppColors.surfaceContainerLow),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? context.primaryButtonBg : context.borderSubtle,
            ),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: selected ? context.primaryButtonFg : context.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
