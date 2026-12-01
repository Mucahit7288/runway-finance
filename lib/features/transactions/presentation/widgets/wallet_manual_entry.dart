import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/calculation_utils.dart';
import '../../../dashboard/providers/capital_provider.dart';

/// İşlem kategorisi görünüm verisi (isim, emoji, ikon).
class WalletCategoryOption {
  final String name;
  final String emoji;
  final IconData icon;

  const WalletCategoryOption(this.name, this.emoji, this.icon);
}

/// Cüzdan işlem kategorileri listesi.
const List<WalletCategoryOption> walletCategories = [
  WalletCategoryOption('Yemek', '🍔', Icons.restaurant_outlined),
  WalletCategoryOption('Ulaşım', '🚌', Icons.directions_bus_outlined),
  WalletCategoryOption('Sigara', '🚬', Icons.smoking_rooms_outlined),
  WalletCategoryOption('Alışveriş', '🛒', Icons.shopping_cart_outlined),
  WalletCategoryOption('Eğlence', '🎮', Icons.celebration_outlined),
  WalletCategoryOption('Sağlık', '🏥', Icons.local_hospital_outlined),
  WalletCategoryOption('Fatura', '📄', Icons.bolt_outlined),
  WalletCategoryOption('Kahve', '☕', Icons.coffee_outlined),
  WalletCategoryOption('Kira', '🏠', Icons.home_outlined),
  WalletCategoryOption('Maaş', '💰', Icons.payments_outlined),
  WalletCategoryOption('Diğer', '📦', Icons.receipt_outlined),
];

/// Verilen kategori adı için emoji ve ikon bilgisini döndürür.
WalletCategoryOption walletCategoryOptionFor(String name) {
  for (final c in walletCategories) {
    if (c.name == name) return c;
  }
  if (name == 'Market') {
    return const WalletCategoryOption(
      'Market',
      '🛒',
      Icons.shopping_cart_outlined,
    );
  }
  return const WalletCategoryOption('Diğer', '📦', Icons.receipt_outlined);
}

/// Manuel gelir / gider girişi için alt sayfa formu.
class WalletManualEntrySheet extends ConsumerStatefulWidget {
  const WalletManualEntrySheet({super.key});

  /// Manuel işlem giriş sheet'ini açar.
  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const WalletManualEntrySheet(),
    );
  }

  @override
  ConsumerState<WalletManualEntrySheet> createState() =>
      _WalletManualEntrySheetState();
}

class _WalletManualEntrySheetState
    extends ConsumerState<WalletManualEntrySheet> {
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
                    mainAxisSize: MainAxisSize.min,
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
                    color: AppColors.onSurface,
                    width: 1.5,
                  ),
                ),
              ),
              autofocus: true,
            ),
            const SizedBox(height: 16),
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
              children: walletCategories.map((cat) {
                final selected = _selectedCategory == cat.name;
                return GestureDetector(
                  onTap: () => setState(() => _selectedCategory = cat.name),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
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
                color: AppColors.onSurface,
                fontSize: 14,
              ),
              decoration: InputDecoration(
                hintText: 'Açıklama ekle...',
                hintStyle: const TextStyle(color: AppColors.outlineVariant),
                prefixIcon: const Icon(
                  Icons.note_outlined,
                  color: AppColors.onSurfaceVariant,
                  size: 18,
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
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor:
                      _isIncome ? AppColors.secondary : AppColors.onSurface,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: Icon(
                  _isIncome
                      ? Icons.add_circle_outline
                      : Icons.remove_circle_outline,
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
