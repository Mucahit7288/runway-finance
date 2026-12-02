import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/theme_colors.dart';

// ── 3. Ara Ödeme Simülasyonu Kartı ───────────────────────────────────────────

class LoanSimulationCard extends StatelessWidget {
  final int simIndex;
  final List<double> presetAmounts;
  final double customAmount;
  final double simSavings;
  final int simMonths;
  final double simMonthlyReduction;
  final String Function(double) formatCurrency;
  final String Function(double) formatShort;
  final ValueChanged<int> onSelect;
  final VoidCallback onCustom;

  const LoanSimulationCard({
    super.key,
    required this.simIndex,
    required this.presetAmounts,
    required this.customAmount,
    required this.simSavings,
    required this.simMonths,
    required this.simMonthlyReduction,
    required this.formatCurrency,
    required this.formatShort,
    required this.onSelect,
    required this.onCustom,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.insights, size: 20, color: context.accentGreen),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Ara Ödeme Simülasyonu',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: context.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Plan dışı ara ödeme ile toplam faiz yükünü ve vade süresini düşürün.',
            style: TextStyle(
              fontSize: 13,
              color: context.textMuted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'ÖDEME TUTARI SEÇİN',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.6,
              color: context.textMuted,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              ...List.generate(3, (i) {
                final selected = simIndex == i;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: LoanSimChip(
                      label: '+${formatShort(presetAmounts[i])}',
                      isSelected: selected,
                      onTap: () => onSelect(i),
                    ),
                  ),
                );
              }),
              Expanded(
                child: LoanSimChip(
                  label: simIndex == 3
                      ? '+${formatShort(customAmount > 0 ? customAmount : 100)}'
                      : 'Özel',
                  isSelected: simIndex == 3,
                  onTap: onCustom,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: context.surfaceLowColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Tahmini Toplam Tasarruf:',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          color: context.textMuted,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      flex: 0,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        child: Container(
                          key: ValueKey(simSavings),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: context.isDark
                                ? context.accentGreen.withValues(alpha: 0.16)
                                : AppColors.secondaryContainer,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            formatCurrency(simSavings),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: context.accentGreen,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: LoanSimResultCard(
                        icon: Icons.timelapse,
                        iconColor: context.accentGreen,
                        labelCaps: 'VADE ETKİSİ',
                        headline: '$simMonths Ay Erken',
                        sub:
                            '${28 - simMonths > 0 ? 28 - simMonths : 1} aya iner',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: LoanSimResultCard(
                        icon: Icons.trending_down,
                        iconColor: context.textMuted,
                        labelCaps: 'ALTERNATİF',
                        headline: '-${formatCurrency(simMonthlyReduction)}',
                        sub: 'Taksit indirimi',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Material(
            color: context.surfaceMidColor,
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              onTap: () => HapticFeedback.lightImpact(),
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  vertical: 12,
                  horizontal: 12,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        'Bu Senaryoyu Seç & Ödemeye Geç',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: context.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      Icons.arrow_forward,
                      size: 18,
                      color: context.textPrimary,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class LoanSimChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const LoanSimChip({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        decoration: BoxDecoration(
          color: isSelected
              ? context.primaryButtonBg
              : context.surfaceLowColor,
          borderRadius: BorderRadius.circular(10),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  )
                ]
              : null,
        ),
        child: Center(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: isSelected
                  ? context.primaryButtonFg
                  : context.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class LoanSimResultCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String labelCaps;
  final String headline;
  final String sub;

  const LoanSimResultCard({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.labelCaps,
    required this.headline,
    required this.sub,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: iconColor),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  labelCaps,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                    color: iconColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: Text(
              headline,
              key: ValueKey(headline),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: context.textPrimary,
              ),
            ),
          ),
          Text(
            sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              color: context.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Özel Ara Ödeme Tutarı Sheet ──────────────────────────────────────────────

Future<void> showLoanCustomExtraPaymentSheet({
  required BuildContext context,
  required ValueChanged<double> onApply,
}) {
  final ctrl = TextEditingController();
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.cardColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        20,
        24,
        MediaQuery.of(sheetContext).viewInsets.bottom + 32,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(
              color: sheetContext.borderSubtle,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Text(
            'Özel Ara Ödeme Tutarı',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: sheetContext.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Ödeme simülasyonu için bir tutar girin.',
            style: TextStyle(fontSize: 13, color: sheetContext.textMuted),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: ctrl,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: false),
            style: TextStyle(color: sheetContext.textPrimary),
            decoration: InputDecoration(
              prefixText: '₺ ',
              hintText: '75.000',
              filled: true,
              fillColor: sheetContext.surfaceLowColor,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: sheetContext.primaryButtonBg,
                foregroundColor: sheetContext.primaryButtonFg,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              onPressed: () {
                final v = double.tryParse(
                  ctrl.text.replaceAll('.', '').replaceAll(',', '.'),
                );
                if (v != null && v > 0) {
                  onApply(v);
                }
                Navigator.pop(sheetContext);
              },
              child: const Text(
                'Simülasyonu Uygula',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
