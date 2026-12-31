import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/theme_colors.dart';
import '../../../../core/utils/calculation_utils.dart';
import '../../../../core/widgets/leita_design_system.dart';

enum AnalyticsPeriod { month, quarter, year }

class AnalyticsCategoryItem {
  final String name;
  final double amount;
  final double ratio;
  final Color color;

  const AnalyticsCategoryItem(this.name, this.amount, this.ratio, this.color);
}

class AnalyticsMonthPoint {
  final String label;
  final double amount;
  final bool isCurrent;

  const AnalyticsMonthPoint(this.label, this.amount, this.isCurrent);
}

class AnalyticsInsight {
  final IconData icon;
  final String title;
  final String badge;
  final bool badgeGreen;
  final String body;

  const AnalyticsInsight({
    required this.icon,
    required this.title,
    required this.badge,
    required this.badgeGreen,
    required this.body,
  });
}

// ── 1. Dönem Seçici ───────────────────────────────────────────────────────────

class AnalyticsPeriodSelector extends StatelessWidget {
  final AnalyticsPeriod selected;
  final ValueChanged<AnalyticsPeriod> onChanged;

  const AnalyticsPeriodSelector({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: context.isDark
            ? context.surfaceMidColor
            : AppColors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(50),
      ),
      child: Row(
        children: [
          _PeriodBtn(
            label: 'Bu Ay',
            selected: selected == AnalyticsPeriod.month,
            onTap: () => onChanged(AnalyticsPeriod.month),
          ),
          _PeriodBtn(
            label: 'Son 3 Ay',
            selected: selected == AnalyticsPeriod.quarter,
            onTap: () => onChanged(AnalyticsPeriod.quarter),
          ),
          _PeriodBtn(
            label: 'Yıllık',
            selected: selected == AnalyticsPeriod.year,
            onTap: () => onChanged(AnalyticsPeriod.year),
          ),
        ],
      ),
    );
  }
}

class _PeriodBtn extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _PeriodBtn({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(50),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: selected ? context.cardColor : Colors.transparent,
                  borderRadius: BorderRadius.circular(50),
                  boxShadow: selected
                      ? [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.06),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                alignment: Alignment.center,
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.3,
                    color: selected ? context.textPrimary : context.textMuted,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── 2. Harcama Hero Kartı ─────────────────────────────────────────────────────

class SpendingHeroCard extends StatelessWidget {
  final double totalSpend;
  final double diff;
  final bool hasPrevData;
  final double changePercent;
  final double dailyAvg;
  final double budgetTarget;
  final AnalyticsPeriod period;

  const SpendingHeroCard({
    super.key,
    required this.totalSpend,
    required this.diff,
    required this.hasPrevData,
    required this.changePercent,
    required this.dailyAvg,
    required this.budgetTarget,
    required this.period,
  });

  @override
  Widget build(BuildContext context) {
    final periodLabel = period == AnalyticsPeriod.month
        ? 'Bu Ayki Harcama'
        : period == AnalyticsPeriod.quarter
            ? '3 Aylık Harcama'
            : 'Yıllık Harcama';

    final isBetter = diff >= 0;
    final diffText = CalculationUtils.formatCurrency(diff.abs());
    final sign = changePercent > 0 ? '+' : '';

    return LeitaHeroCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  periodLabel.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.8,
                    color: context.textMuted,
                  ),
                ),
              ),
              if (hasPrevData) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: isBetter
                        ? (context.isDark
                            ? context.accentGreen.withValues(alpha: 0.18)
                            : AppColors.secondaryFixed.withValues(alpha: 0.5))
                        : (context.isDark
                            ? context.accentRed.withValues(alpha: 0.18)
                            : AppColors.errorContainer.withValues(alpha: 0.5)),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isBetter ? Icons.trending_down : Icons.trending_up,
                        size: 14,
                        color: isBetter
                            ? (context.isDark
                                ? context.accentGreen
                                : AppColors.onSecondaryContainer)
                            : context.accentRed,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        '$sign%${changePercent.abs().toStringAsFixed(1)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: isBetter
                              ? (context.isDark
                                  ? context.accentGreen
                                  : AppColors.onSecondaryContainer)
                              : context.accentRed,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),

          Text(
            CalculationUtils.formatCurrency(totalSpend),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 30,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.8,
              color: context.textPrimary,
            ),
          ),
          const SizedBox(height: 4),

          if (hasPrevData)
            RichText(
              text: TextSpan(
                style: TextStyle(
                  fontSize: 13,
                  color: context.textMuted,
                ),
                children: [
                  const TextSpan(text: 'Önceki döneme kıyasla '),
                  TextSpan(
                    text: '$diffText ${isBetter ? 'daha az' : 'daha fazla'}',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: context.textPrimary,
                    ),
                  ),
                  const TextSpan(text: ' harcadınız.'),
                ],
              ),
            )
          else
            Text(
              'Önceki dönem kaydı oluştuğunda karşılaştırma gösterilir.',
              style: TextStyle(
                fontSize: 12,
                color: context.textMuted,
              ),
            ),
          const SizedBox(height: 16),

          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: context.accentGreen,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Günlük Ort: ${CalculationUtils.formatCurrency(dailyAvg)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: context.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Hedef: ${CalculationUtils.formatCurrency(budgetTarget)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: context.textMuted,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── 3. Kategori Dağılımı ──────────────────────────────────────────────────────

class CategoryBreakdownCard extends StatelessWidget {
  final List<AnalyticsCategoryItem> categories;

  const CategoryBreakdownCard({super.key, required this.categories});

  @override
  Widget build(BuildContext context) {
    return LeitaHeroCard(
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
                      'Harcama Dağılımı',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: context.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'KATEGORİYE GÖRE BÜTÇE',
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
              Icon(
                Icons.donut_small_outlined,
                size: 22,
                color: context.textMuted,
              ),
            ],
          ),
          const SizedBox(height: 16),

          if (categories.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'Seçili dönemde kategori harcaması bulunmuyor.',
                style: TextStyle(
                  fontSize: 13,
                  color: context.textMuted,
                ),
              ),
            )
          else ...[
            _CategoryDonutChart(categories: categories),
            const SizedBox(height: 18),
            Container(
              decoration: BoxDecoration(
                color: context.surfaceLowColor.withValues(
                  alpha: context.isDark ? 0.5 : 0.65,
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: context.cardBorder),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < categories.length; i++) ...[
                    _CategoryRow(item: categories[i]),
                    if (i < categories.length - 1)
                      Divider(
                        height: 1,
                        indent: 14,
                        endIndent: 14,
                        color: context.cardBorder,
                      ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CategoryDonutChart extends StatelessWidget {
  final List<AnalyticsCategoryItem> categories;

  const _CategoryDonutChart({required this.categories});

  @override
  Widget build(BuildContext context) {
    final total = categories.fold<double>(0.0, (sum, c) => sum + c.amount);

    return Center(
      child: SizedBox(
        width: 176,
        height: 176,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              size: const Size(176, 176),
              painter: _SegmentedDonutPainter(
                categories: categories,
                trackColor: context.surfaceLowColor,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Toplam Gider',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: context.textMuted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      CalculationUtils.formatCurrency(total),
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                        color: context.textPrimary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SegmentedDonutPainter extends CustomPainter {
  final List<AnalyticsCategoryItem> categories;
  final Color trackColor;

  _SegmentedDonutPainter({
    required this.categories,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 18.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = trackColor;
    canvas.drawCircle(center, radius, trackPaint);

    final positive = categories.where((c) => c.ratio > 0).toList();
    if (positive.isEmpty) return;

    final gap = positive.length > 1 ? 0.14 : 0.0;
    final totalSweep = 2 * pi;
    final totalRatio = positive.fold<double>(0.0, (sum, c) => sum + c.ratio);
    if (totalRatio <= 0) return;

    var startAngle = -pi / 2;
    for (final cat in positive) {
      final rawSweep = (cat.ratio / totalRatio) * totalSweep;
      final drawSweep = max(0.06, rawSweep - gap);
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..color = cat.color;
      canvas.drawArc(rect, startAngle + gap / 2, drawSweep, false, paint);
      startAngle += rawSweep;
    }
  }

  @override
  bool shouldRepaint(covariant _SegmentedDonutPainter oldDelegate) {
    return oldDelegate.categories != categories ||
        oldDelegate.trackColor != trackColor;
  }
}

class _CategoryRow extends StatelessWidget {
  final AnalyticsCategoryItem item;
  const _CategoryRow({required this.item});

  @override
  Widget build(BuildContext context) {
    final pct = (item.ratio * 100).round();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      child: Row(
        children: [
          Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: item.color,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              item.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: context.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: context.cardColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '%$pct',
              maxLines: 1,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: context.textMuted,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            flex: 0,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                CalculationUtils.formatCurrency(item.amount),
                maxLines: 1,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: context.textPrimary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── 4. Aylık Trend (Line Chart) ───────────────────────────────────────────────

class MonthlyTrendCard extends StatelessWidget {
  final List<AnalyticsMonthPoint> monthlyData;

  const MonthlyTrendCard({super.key, required this.monthlyData});

  @override
  Widget build(BuildContext context) {
    final rangeLabel = monthlyData.length >= 2
        ? '${monthlyData.first.label} - ${monthlyData.last.label}'
        : '';
    final chartSummary = monthlyData.isEmpty
        ? 'Aylık harcama eğilimi grafiği'
        : 'Son ${monthlyData.length} aylık harcama eğilimi: '
            '${monthlyData.map((p) => '${p.label} ${CalculationUtils.formatCurrency(p.amount)}').join(', ')}';

    return LeitaHeroCard(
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
                      'Aylık Harcama Eğilimi',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: context.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'SON 6 AY',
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
              const SizedBox(width: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.calendar_today_outlined,
                    size: 16,
                    color: context.textMuted,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    rangeLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: context.textMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),

          Semantics(
            label: chartSummary,
            child: ExcludeSemantics(
              child: SizedBox(
                height: 144,
                width: double.infinity,
                child: CustomPaint(
                  painter: _LineChartPainter(
                    data: monthlyData,
                    lineColor: context.textPrimary,
                    dashColor: context.surfaceMidColor,
                    pointFillColor: context.cardColor,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),

          ExcludeSemantics(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: monthlyData.map((p) {
                return Flexible(
                  child: Text(
                    p.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: p.isCurrent ? FontWeight.w700 : FontWeight.w500,
                      color: p.isCurrent
                          ? context.textPrimary
                          : context.textMuted,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Line Chart CustomPainter ──────────────────────────────────────────────────

class _LineChartPainter extends CustomPainter {
  final List<AnalyticsMonthPoint> data;
  final Color lineColor;
  final Color dashColor;
  final Color pointFillColor;

  const _LineChartPainter({
    required this.data,
    required this.lineColor,
    required this.dashColor,
    required this.pointFillColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (data.length < 2) return;

    final maxY = data.map((d) => d.amount).fold(0.0, max);
    final minY = data.map((d) => d.amount).fold(double.infinity, min);
    final range = maxY - minY;

    final points = <Offset>[];
    for (int i = 0; i < data.length; i++) {
      final x = size.width * i / (data.length - 1);
      final normalizedY = range > 0 ? (data[i].amount - minY) / range : 0.1;
      final y = size.height * 0.9 - normalizedY * size.height * 0.8;
      points.add(Offset(x, y));
    }

    final avgY =
        points.map((p) => p.dy).fold(0.0, (s, y) => s + y) / points.length;
    final dashPaint = Paint()
      ..color = dashColor
      ..strokeWidth = 1;
    double dashX = 0;
    while (dashX < size.width) {
      canvas.drawLine(Offset(dashX, avgY), Offset(dashX + 4, avgY), dashPaint);
      dashX += 7;
    }

    final areaPath = Path()..moveTo(points.first.dx, points.first.dy);
    for (int i = 1; i < points.length; i++) {
      final prev = points[i - 1];
      final curr = points[i];
      final cpX = (prev.dx + curr.dx) / 2;
      areaPath.cubicTo(cpX, prev.dy, cpX, curr.dy, curr.dx, curr.dy);
    }
    areaPath
      ..lineTo(points.last.dx, size.height)
      ..lineTo(points.first.dx, size.height)
      ..close();

    final areaGradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        lineColor.withValues(alpha: 0.08),
        lineColor.withValues(alpha: 0.00),
      ],
    );
    canvas.drawPath(
      areaPath,
      Paint()
        ..shader = areaGradient.createShader(
          Rect.fromLTWH(0, 0, size.width, size.height),
        ),
    );

    final linePath = Path()..moveTo(points.first.dx, points.first.dy);
    for (int i = 1; i < points.length; i++) {
      final prev = points[i - 1];
      final curr = points[i];
      final cpX = (prev.dx + curr.dx) / 2;
      linePath.cubicTo(cpX, prev.dy, cpX, curr.dy, curr.dx, curr.dy);
    }

    final linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    canvas.drawPath(linePath, linePaint);

    for (int i = 0; i < points.length; i++) {
      final p = points[i];
      final isLast = i == points.length - 1;
      if (isLast) {
        canvas.drawCircle(p, 5, Paint()..color = lineColor);
        canvas.drawCircle(p, 3, Paint()..color = pointFillColor);
      } else {
        canvas.drawCircle(p, 4, Paint()..color = pointFillColor);
        canvas.drawCircle(
          p,
          4,
          Paint()
            ..color = lineColor
            ..strokeWidth = 2
            ..style = PaintingStyle.stroke,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_LineChartPainter old) =>
      old.data != data ||
      old.lineColor != lineColor ||
      old.dashColor != dashColor ||
      old.pointFillColor != pointFillColor;
}

// ── 5. Burn Rate Kartı ────────────────────────────────────────────────────────

class BurnRateCard extends StatelessWidget {
  final double? monthsLeft;
  final double availableBalance;
  final bool isSafe;

  const BurnRateCard({
    super.key,
    required this.monthsLeft,
    required this.availableBalance,
    required this.isSafe,
  });

  @override
  Widget build(BuildContext context) {
    final burnPercent = monthsLeft != null
        ? (monthsLeft! / 12.0).clamp(0.0, 1.0)
        : 0.0;
    final hasBalance = availableBalance > 0;

    return LeitaHeroCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: context.surfaceMidColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.hourglass_bottom_outlined,
                  size: 20,
                  color: !hasBalance
                      ? context.textMuted
                      : (isSafe ? context.accentGreen : context.accentRed),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Nakit Akışı & Burn Rate',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: context.textPrimary,
                      ),
                    ),
                    Text(
                      'Mevcut harcama hızına göre',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: context.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: !hasBalance
                      ? context.surfaceLowColor
                      : (isSafe
                          ? (context.isDark
                              ? context.accentGreen.withValues(alpha: 0.18)
                              : AppColors.secondaryFixed)
                          : (context.isDark
                              ? context.accentRed.withValues(alpha: 0.18)
                              : AppColors.errorContainer)),
                  borderRadius: BorderRadius.circular(20),
                  border: !hasBalance
                      ? Border.all(color: context.borderSubtle)
                      : null,
                ),
                child: Text(
                  !hasBalance
                      ? 'VERİ YOK'
                      : (isSafe ? 'GÜVENLİ' : 'RİSKLİ'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                    color: !hasBalance
                        ? context.textMuted
                        : (isSafe ? context.accentGreen : context.accentRed),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          if (monthsLeft != null)
            RichText(
              text: TextSpan(
                style: TextStyle(
                  fontSize: 14,
                  color: context.textPrimary,
                  height: 1.5,
                ),
                children: [
                  const TextSpan(text: 'Mevcut harcama hızıyla '),
                  TextSpan(
                    text: '${monthsLeft!.toStringAsFixed(1)} ay',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const TextSpan(text: ' yetecek nakitiniz var.'),
                ],
              ),
            )
          else
            Text(
              availableBalance <= 0
                  ? 'Henüz aktif bakiye tanımlanmadı (${CalculationUtils.formatCurrency(0)}).'
                  : 'Son 30 günde harcama kaydı olmadığından tükenme hızı henüz hesaplanmadı.',
              style: TextStyle(
                fontSize: 13,
                color: context.textMuted,
                height: 1.45,
              ),
            ),
          const SizedBox(height: 14),

          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: burnPercent,
              minHeight: 10,
              backgroundColor: context.isDark
                  ? context.surfaceMidColor
                  : AppColors.surfaceContainerHigh,
              valueColor: AlwaysStoppedAnimation<Color>(
                isSafe ? context.accentGreen : context.accentRed,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  '0 Ay',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: context.textMuted,
                  ),
                ),
              ),
              Flexible(
                child: Text(
                  '12+ Ay',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: context.textMuted,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── 6. Finansal İçgörüler ─────────────────────────────────────────────────────

class AnalyticsInsightsSection extends StatelessWidget {
  final List<AnalyticsInsight> insights;

  const AnalyticsInsightsSection({super.key, required this.insights});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Finansal İçgörüler',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: context.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'AKILLI ÖNERİ',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
                color: context.accentGreen,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        ...insights.map((ins) => _InsightCard(insight: ins)),
      ],
    );
  }
}

class _InsightCard extends StatelessWidget {
  final AnalyticsInsight insight;
  const _InsightCard({required this.insight});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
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
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: context.surfaceMidColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(insight.icon, size: 20, color: context.textPrimary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        insight.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: context.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: insight.badgeGreen
                            ? (context.isDark
                                ? context.accentGreen.withValues(alpha: 0.18)
                                : AppColors.secondaryFixed.withValues(alpha: 0.4))
                            : context.surfaceMidColor,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        insight.badge,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: insight.badgeGreen
                              ? (context.isDark
                                  ? context.accentGreen
                                  : AppColors.onSecondaryContainer)
                              : context.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  insight.body,
                  style: TextStyle(
                    fontSize: 13,
                    color: context.textMuted,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
