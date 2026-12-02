import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/theme_colors.dart';
import 'add_tx_models.dart';

/// İşlem tipi seçici (Gider / Gelir / Transfer).
class AddTxTypeSelector extends StatelessWidget {
  final TxType selected;
  final ValueChanged<TxType> onChanged;

  const AddTxTypeSelector({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: context.surfaceMidColor,
          borderRadius: BorderRadius.circular(50),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: _TypePill(
                icon: Icons.arrow_outward,
                label: 'Gider',
                type: TxType.expense,
                selected: selected,
                onTap: () => _handleTap(TxType.expense),
              ),
            ),
            Flexible(
              child: _TypePill(
                icon: Icons.arrow_downward,
                label: 'Gelir',
                type: TxType.income,
                selected: selected,
                onTap: () => _handleTap(TxType.income),
              ),
            ),
            Flexible(
              child: _TypePill(
                icon: Icons.sync_alt,
                label: 'Transfer',
                type: TxType.transfer,
                selected: selected,
                onTap: () => _handleTap(TxType.transfer),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handleTap(TxType type) {
    HapticFeedback.selectionClick();
    onChanged(type);
  }
}

class _TypePill extends StatelessWidget {
  final IconData icon;
  final String label;
  final TxType type;
  final TxType selected;
  final VoidCallback onTap;

  const _TypePill({
    required this.icon,
    required this.label,
    required this.type,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isSelected = selected == type;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? context.primaryButtonBg : Colors.transparent,
          borderRadius: BorderRadius.circular(50),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: isSelected ? context.primaryButtonFg : context.textMuted,
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.2,
                  color:
                      isSelected ? context.primaryButtonFg : context.textMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
