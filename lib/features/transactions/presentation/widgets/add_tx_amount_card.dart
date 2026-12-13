import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/theme_colors.dart';

/// Tutar gösterim kartı ve hızlı tutar artırma çipleri (`+50 ₺`, `+100 ₺`, `+250 ₺`, `+500 ₺`).
class AddTxAmountCard extends StatefulWidget {
  final String rawInput;
  final int quickAddTick;
  final ValueChanged<int> onQuickAdd;

  const AddTxAmountCard({
    super.key,
    required this.rawInput,
    required this.quickAddTick,
    required this.onQuickAdd,
  });

  /// Ham sayısal metni (`""`, `"5"`, `"1250"`, `"500,5"`) Türkçe para görünümüne çevirir.
  static String formatInput(String rawInput) {
    final trimmed = rawInput.trim();
    if (trimmed.isEmpty) return '0';

    final hasComma = trimmed.contains(',');
    final parts = trimmed.split(',');
    var intPart = parts.first.replaceAll(RegExp(r'[^0-9]'), '');
    if (intPart.isEmpty) intPart = '0';
    // Baştaki gereksiz sıfırları temizle ("05" -> "5")
    if (intPart.length > 1) {
      intPart = int.parse(intPart).toString();
    }
    final formattedInt = intPart.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (m) => '.',
    );
    if (!hasComma) return formattedInt;

    final fracPart =
        parts.length > 1 ? parts[1].replaceAll(RegExp(r'[^0-9]'), '') : '';
    final clampedFrac =
        fracPart.length > 2 ? fracPart.substring(0, 2) : fracPart;
    return '$formattedInt,$clampedFrac';
  }

  /// Ham sayısal metni `double` değere çevirir (`"1250,5"` -> `1250.5`).
  static double parseInput(String rawInput) {
    final trimmed = rawInput.trim();
    if (trimmed.isEmpty) return 0.0;
    final normalized = trimmed.replaceAll('.', '').replaceAll(',', '.');
    return double.tryParse(normalized) ?? 0.0;
  }

  @override
  State<AddTxAmountCard> createState() => _AddTxAmountCardState();
}

class _AddTxAmountCardState extends State<AddTxAmountCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Animation<double> _valueAnimation;
  late Animation<double> _scaleAnimation;
  late double _displayedValue;

  static const _quickAmounts = [50, 100, 250, 500];

  @override
  void initState() {
    super.initState();
    _displayedValue = AddTxAmountCard.parseInput(widget.rawInput);
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
    );
    _valueAnimation = AlwaysStoppedAnimation(_displayedValue);
    _scaleAnimation = const AlwaysStoppedAnimation(1.0);

    _controller.addListener(() {
      setState(() {
        _displayedValue = _valueAnimation.value;
      });
    });
  }

  @override
  void didUpdateWidget(covariant AddTxAmountCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.rawInput == oldWidget.rawInput &&
        widget.quickAddTick == oldWidget.quickAddTick) {
      return;
    }

    final target = AddTxAmountCard.parseInput(widget.rawInput);
    if (widget.quickAddTick != oldWidget.quickAddTick) {
      // Hızlı tutar çipine basıldığında mevcut tutardan yeni tutara akıcı geçiş
      final start = _displayedValue;
      _valueAnimation = Tween<double>(begin: start, end: target).animate(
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
      _displayedValue = target;
      _valueAnimation = AlwaysStoppedAnimation(_displayedValue);
      _scaleAnimation = const AlwaysStoppedAnimation(1.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _renderAnimatedValue() {
    if (!_controller.isAnimating) {
      return AddTxAmountCard.formatInput(widget.rawInput);
    }
    if (!widget.rawInput.contains(',')) {
      return AddTxAmountCard.formatInput(_displayedValue.round().toString());
    }
    final fixed = _displayedValue.toStringAsFixed(2).replaceAll('.', ',');
    return AddTxAmountCard.formatInput(fixed);
  }

  @override
  Widget build(BuildContext context) {
    final formatted = _renderAnimatedValue();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
      decoration: BoxDecoration(
        color: context.cardColor,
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
          Text(
            'TUTAR BELİRLEYİN',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.8,
              color: context.textMuted,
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
                  Text(
                    '₺',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: context.textMuted,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    formatted,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 34,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.8,
                      color: context.textPrimary,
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
        color: context.surfaceLowColor,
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
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: context.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
