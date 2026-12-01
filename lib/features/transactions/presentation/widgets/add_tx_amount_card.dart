import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_colors.dart';

/// Tutar gösterim kartı ve hızlı tutar artırma çipleri (`+50 ₺`, `+100 ₺`, `+250 ₺`, `+500 ₺`).
class AddTxAmountCard extends StatefulWidget {
  final int rawCents;
  final int quickAddTick;
  final ValueChanged<int> onQuickAdd;

  const AddTxAmountCard({
    super.key,
    required this.rawCents,
    required this.quickAddTick,
    required this.onQuickAdd,
  });

  /// Kuruş değerini Türkçe para formatına çevirir (örn. `1.250,00`).
  static String formatCents(int rawCents) {
    final clamped = rawCents < 0 ? 0 : rawCents;
    final liras = clamped ~/ 100;
    final cents = clamped % 100;
    final liraStr = liras == 0
        ? '0'
        : liras.toString().replaceAllMapped(
              RegExp(r'\B(?=(\d{3})+(?!\d))'),
              (m) => '.',
            );
    return '$liraStr,${cents.toString().padLeft(2, '0')}';
  }

  @override
  State<AddTxAmountCard> createState() => _AddTxAmountCardState();
}

class _AddTxAmountCardState extends State<AddTxAmountCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Animation<double> _centsAnimation;
  late Animation<double> _scaleAnimation;
  late double _displayedCents;

  static const _quickAmounts = [50, 100, 250, 500];

  @override
  void initState() {
    super.initState();
    _displayedCents = widget.rawCents.toDouble();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
    );
    _centsAnimation = AlwaysStoppedAnimation(_displayedCents);
    _scaleAnimation = const AlwaysStoppedAnimation(1.0);

    _controller.addListener(() {
      setState(() {
        _displayedCents = _centsAnimation.value;
      });
    });
  }

  @override
  void didUpdateWidget(covariant AddTxAmountCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.rawCents == oldWidget.rawCents &&
        widget.quickAddTick == oldWidget.quickAddTick) {
      return;
    }

    if (widget.quickAddTick != oldWidget.quickAddTick) {
      // Hızlı tutar çipine basıldığında mevcut tutardan yeni tutara akıcı geçiş
      final start = _displayedCents;
      final end = widget.rawCents.toDouble();
      _centsAnimation = Tween<double>(begin: start, end: end).animate(
        CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
      );
      _scaleAnimation = TweenSequence<double>([
        TweenSequenceItem(
          tween: Tween<double>(begin: 1.0, end: 1.045)
              .chain(CurveTween(curve: Curves.easeOut)),
          weight: 45,
        ),
        TweenSequenceItem(
          tween: Tween<double>(begin: 1.045, end: 1.0)
              .chain(CurveTween(curve: Curves.easeInOut)),
          weight: 55,
        ),
      ]).animate(_controller);
      _controller.forward(from: 0);
    } else {
      // Tuş takımı girişinde anlık, gecikmesiz güncelleme
      _controller.stop();
      _displayedCents = widget.rawCents.toDouble();
      _centsAnimation = AlwaysStoppedAnimation(_displayedCents);
      _scaleAnimation = const AlwaysStoppedAnimation(1.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final formatted = AddTxAmountCard.formatCents(_displayedCents.round());

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          const Text(
            'TUTAR BELİRLEYİN',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.8,
              color: AppColors.outline,
            ),
          ),
          const SizedBox(height: 4),
          ScaleTransition(
            scale: _scaleAnimation,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  const Text(
                    '₺',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: AppColors.outline,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    formatted,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 34,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.8,
                      color: AppColors.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: _quickAmounts.asMap().entries.map((entry) {
              final index = entry.key;
              final amount = entry.value;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: index == _quickAmounts.length - 1 ? 0 : 6,
                  ),
                  child: _QuickAmountChip(
                    label: '+$amount ₺',
                    onTap: () {
                      HapticFeedback.selectionClick();
                      widget.onQuickAdd(amount);
                    },
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _QuickAmountChip extends StatefulWidget {
  final String label;
  final VoidCallback onTap;

  const _QuickAmountChip({
    required this.label,
    required this.onTap,
  });

  @override
  State<_QuickAmountChip> createState() => _QuickAmountChipState();
}

class _QuickAmountChipState extends State<_QuickAmountChip> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: _pressed ? 0.94 : 1.0,
      duration: const Duration(milliseconds: 90),
      curve: Curves.easeOut,
      child: Material(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: widget.onTap,
          onHighlightChanged: (highlighted) {
            if (_pressed != highlighted) {
              setState(() => _pressed = highlighted);
            }
          },
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            alignment: Alignment.center,
            child: Text(
              widget.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
