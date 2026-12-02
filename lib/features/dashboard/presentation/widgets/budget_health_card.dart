import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/theme_colors.dart';
import '../../../../core/utils/app_toast.dart';
import '../../../../core/utils/calculation_utils.dart';
import '../../providers/capital_provider.dart';

/// Günlük/aylık bütçe limitleri ve güvenli günlük harcama özeti (Burn Rate) kartı.
class BudgetHealthCard extends ConsumerWidget {
  final CapitalState capitalState;

  const BudgetHealthCard({
    super.key,
    required this.capitalState,
  });

  Color _progressColor(BuildContext context, double progress) {
    if (progress >= 1.0) return context.accentRed;
    if (progress > 0.8) {
      return context.isDark ? AppColors.warning : AppColors.onWarningContainer;
    }
    return context.accentGreen;
  }

  void _showLimitsSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _LimitsEditSheet(
        initialDaily: capitalState.dailySpendingLimit,
        initialMonthly: capitalState.monthlySpendingLimit,
        hostContext: context,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dailySpent = capitalState.todayTotalExpense;
    final dailyLimit = capitalState.dailySpendingLimit;
    final dailyPercent = capitalState.dailyLimitProgress;

    final monthlySpent = capitalState.currentMonthTotalExpense;
    final monthlyLimit = capitalState.monthlySpendingLimit;
    final monthlyPercent = capitalState.monthlyLimitProgress;

    final isOver =
        (dailyLimit > 0 && dailySpent > dailyLimit) ||
        (monthlyLimit > 0 && monthlySpent > monthlyLimit);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isOver
              ? context.accentRed.withValues(alpha: 0.35)
              : (context.isDark
                  ? context.borderSubtle
                  : AppColors.surfaceVariant),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Başlık + Durum Rozeti + Düzenle
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: context.surfaceMidColor,
                ),
                child: Icon(
                  Icons.donut_large,
                  size: 16,
                  color: context.textPrimary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Bütçe & Sağlık',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: context.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isOver
                                ? context.accentRed
                                : context.accentGreen,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            isOver ? 'Limit Aşıldı' : 'Kontrol Altında',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: isOver
                                  ? context.accentRed
                                  : context.accentGreen,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Semantics(
                button: true,
                label: 'Harcama limitlerini düzenle',
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      _showLimitsSheet(context);
                    },
                    child: ConstrainedBox(
                      constraints:
                          const BoxConstraints(minWidth: 48, minHeight: 48),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.tune,
                                size: 14, color: context.textPrimary),
                            const SizedBox(width: 4),
                            Text(
                              'Düzenle',
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: context.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // 1. Günlük Limit
          _LimitProgressRow(
            icon: Icons.today_outlined,
            label: 'Günlük Limit',
            spent: dailySpent,
            limit: dailyLimit,
            progress: dailyPercent,
            progressColor: _progressColor(context, dailyPercent),
          ),

          const SizedBox(height: 14),

          // 2. Aylık Limit
          _LimitProgressRow(
            icon: Icons.calendar_month_outlined,
            label: 'Aylık Limit',
            spent: monthlySpent,
            limit: monthlyLimit,
            progress: monthlyPercent,
            progressColor: _progressColor(context, monthlyPercent),
          ),

          const SizedBox(height: 14),
          Divider(
            height: 1,
            color: context.isDark
                ? context.borderSubtle
                : AppColors.surfaceVariant,
          ),
          const SizedBox(height: 10),

          // 3. Burn Rate kompakt tek satır alt bilgi
          Row(
            children: [
              Icon(
                Icons.speed,
                size: 14,
                color: context.textMuted,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  capitalState.safeDailyLimit > 0
                      ? 'Güvenli günlük: ${CalculationUtils.formatCurrency(capitalState.safeDailyLimit)}'
                      : (dailyLimit > 0
                          ? 'Bugün kalan: ${CalculationUtils.formatCurrency((dailyLimit - dailySpent).clamp(0.0, double.infinity))}'
                          : 'Güvenli günlük: ${CalculationUtils.formatCurrency(capitalState.safeDailyLimit)}'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: context.textMuted,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${capitalState.daysLeftToTarget} gün kaldı',
                maxLines: 1,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: context.textPrimary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LimitProgressRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final double spent;
  final double limit;
  final double progress;
  final Color progressColor;

  const _LimitProgressRow({
    required this.icon,
    required this.label,
    required this.spent,
    required this.limit,
    required this.progress,
    required this.progressColor,
  });

  @override
  Widget build(BuildContext context) {
    final isExceeded = spent > limit && limit > 0;
    final remainingOrExcess = isExceeded ? spent - limit : (limit - spent).clamp(0.0, double.infinity);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  Icon(icon, size: 14, color: context.textMuted),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: context.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                '${CalculationUtils.formatCurrency(spent)} / ${CalculationUtils.formatCurrency(limit)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: progressColor,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: progress.clamp(0.0, 1.0),
            minHeight: 7,
            backgroundColor: context.surfaceMidColor,
            valueColor: AlwaysStoppedAnimation<Color>(progressColor),
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: Text(
                '%${(progress * 100).toStringAsFixed(0)} harcandı',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: progressColor,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                isExceeded
                    ? '${CalculationUtils.formatCurrency(remainingOrExcess)} aşıldı'
                    : 'Kalan: ${CalculationUtils.formatCurrency(remainingOrExcess)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
                style: TextStyle(
                  fontSize: 11,
                  color: isExceeded ? context.accentRed : context.textMuted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _LimitsEditSheet extends ConsumerStatefulWidget {
  final double initialDaily;
  final double initialMonthly;
  final BuildContext hostContext;

  const _LimitsEditSheet({
    required this.initialDaily,
    required this.initialMonthly,
    required this.hostContext,
  });

  @override
  ConsumerState<_LimitsEditSheet> createState() => _LimitsEditSheetState();
}

class _LimitsEditSheetState extends ConsumerState<_LimitsEditSheet> {
  late final TextEditingController _dailyCtrl;
  late final TextEditingController _monthlyCtrl;

  @override
  void initState() {
    super.initState();
    _dailyCtrl = TextEditingController(
      text: widget.initialDaily.toStringAsFixed(0),
    );
    _monthlyCtrl = TextEditingController(
      text: widget.initialMonthly.toStringAsFixed(0),
    );
  }

  @override
  void dispose() {
    _dailyCtrl.dispose();
    _monthlyCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 24,
          right: 24,
          top: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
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
            const SizedBox(height: 16),
            Text(
              'Bütçe & Harcama Limitleri',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: context.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Harcamalarınızı kontrol altında tutmak için günlük ve aylık limitlerinizi güncelleyin.',
              style: TextStyle(
                fontSize: 12,
                color: context.textMuted,
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _dailyCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Günlük Harcama Limiti (₺)',
                hintText: '1000',
                prefixIcon: const Icon(Icons.today_outlined),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _monthlyCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Aylık Harcama Limiti (₺)',
                hintText: '25000',
                prefixIcon: const Icon(Icons.calendar_month_outlined),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: context.primaryButtonBg,
                  foregroundColor: context.primaryButtonFg,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () {
                  final daily = double.tryParse(
                        _dailyCtrl.text.replaceAll(',', '.'),
                      ) ??
                      widget.initialDaily;
                  final monthly = double.tryParse(
                        _monthlyCtrl.text.replaceAll(',', '.'),
                      ) ??
                      widget.initialMonthly;
                  ref
                      .read(capitalProvider.notifier)
                      .setSpendingLimits(daily: daily, monthly: monthly);
                  Navigator.pop(context);
                  if (widget.hostContext.mounted) {
                    AppToast.showSuccess(
                      widget.hostContext,
                      'Harcama limitleri güncellendi!',
                    );
                  }
                },
                child: const Text(
                  'Limitleri Kaydet',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
