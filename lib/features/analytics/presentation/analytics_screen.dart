import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/calculation_utils.dart';
import '../../dashboard/providers/capital_provider.dart';
import '../../settings/presentation/profile_security_screen.dart';
import '../../../widgets/report_export_sheet.dart';

// ─────────────────────────────────────────────────────────
//  Dönem seçimi state
// ─────────────────────────────────────────────────────────
enum _Period { month, quarter, year }

final _periodProvider = StateProvider<_Period>((_) => _Period.month);

// ═══════════════════════════════════════════════════════════
//  ANA ANALİZ EKRANI
// ═══════════════════════════════════════════════════════════
class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(capitalProvider);
    final period = ref.watch(_periodProvider);

    // Dönem katsayısı (1x / 3x / 12x)
    final multiplier = period == _Period.month
        ? 1.0
        : period == _Period.quarter
            ? 3.0
            : 12.0;

    // Harcama tutarı
    final baseSpend = state.totalSpentAllTime > 0
        ? state.totalSpentAllTime
        : 18450.0; // demo
    final totalSpend = baseSpend * (multiplier > 1 ? multiplier * 0.9 : 1);
    final prevSpend = totalSpend * 1.084; // geçen dönem %8.4 fazlaydı
    final diff = prevSpend - totalSpend;
    final dailyAvg = totalSpend / (30 * multiplier);

    // Hedef
    final budgetTarget = state.baseDailyLimit * 30 * multiplier;

    // Kategori verileri (gerçek işlemlerden türet)
    final transactions = state.recentTransactions;
    final categoryData = _buildCategoryData(transactions, totalSpend);

    // Son 6 aylık trend
    final monthlyTrend = _buildMonthlyTrend(transactions);

    // Burn rate
    final dailyBurn = state.todaySpent > 0 ? state.todaySpent : state.baseDailyLimit;
    final monthsLeft = dailyBurn > 0
        ? (state.remainingCapital / (dailyBurn * 30)).clamp(0.0, 24.0)
        : 8.0;
    final isSafe = !state.isOverBudgetToday;

    // İçgörüler
    final insights = _buildInsights(state, isSafe);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(context, ref),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Dönem Filtresi
              _PeriodSelector(),
              const SizedBox(height: 16),

              // 2. Toplam Harcama Hero Kartı
              _SpendingHeroCard(
                totalSpend: totalSpend,
                diff: diff,
                dailyAvg: dailyAvg,
                budgetTarget: budgetTarget,
                period: period,
              ),
              const SizedBox(height: 16),

              // 3. Harcama Dağılımı (Kategori)
              _CategoryBreakdownCard(categories: categoryData),
              const SizedBox(height: 16),

              // 4. Aylık Harcama Eğilimi (Line Chart)
              _MonthlyTrendCard(monthlyData: monthlyTrend),
              const SizedBox(height: 16),

              // 5. Burn Rate (özel kart — LeitaWallet özelliği)
              _BurnRateCard(
                monthsLeft: monthsLeft,
                isSafe: isSafe,
              ),
              const SizedBox(height: 16),

              // 6. Finansal İçgörüler
              _InsightsSection(insights: insights),
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context, WidgetRef ref) {
    return AppBar(
      backgroundColor: AppColors.surfaceContainerLowest.withValues(alpha: 0.92),
      elevation: 0,
      scrolledUnderElevation: 1,
      shadowColor: AppColors.outlineVariant.withValues(alpha: 0.3),
      titleSpacing: 20,
      title: const Text(
        'Analiz',
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: AppColors.onSurface,
        ),
      ),
      actions: [
        IconButton(
          icon: const Icon(
            Icons.ios_share_outlined,
            size: 20,
            color: AppColors.onSurface,
          ),
          tooltip: 'Rapor Dışa Aktar',
          onPressed: () => ReportExportSheet.show(context, ref),
        ),
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: GestureDetector(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ProfileSecurityScreen()),
              );
            },
            child: Container(
              width: 32,
              height: 32,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.onSurface,
              ),
              child: const Icon(Icons.person, size: 18, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }

  // ── Veri üretimi ─────────────────────────────────────────

  List<_CategoryItem> _buildCategoryData(
    List<TransactionEntry> transactions,
    double total,
  ) {
    // Kategori toplamları
    final map = <String, double>{};
    for (final t in transactions) {
      map[t.category] = (map[t.category] ?? 0) + t.amount;
    }

    // Demo veri (gerçek yoksa)
    if (map.isEmpty) {
      return [
        _CategoryItem('Konut & Kira', 0.35, AppColors.onSurface),
        _CategoryItem('Mutfak & Market', 0.25, AppColors.onSurfaceVariant),
        _CategoryItem('Ulaşım', 0.15, AppColors.outline),
        _CategoryItem('Eğlence', 0.10, AppColors.outlineVariant),
        _CategoryItem('Diğer', 0.15, AppColors.surfaceContainerHighest),
      ];
    }

    // Gerçek veri
    final sorted = map.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final colors = [
      AppColors.onSurface,
      AppColors.onSurfaceVariant,
      AppColors.outline,
      AppColors.outlineVariant,
      AppColors.surfaceContainerHighest,
    ];
    final items = <_CategoryItem>[];
    double otherTotal = 0;
    for (int i = 0; i < sorted.length; i++) {
      if (i < 4) {
        final ratio = total > 0 ? sorted[i].value / total : 0.0;
        items.add(_CategoryItem(sorted[i].key, ratio, colors[i]));
      } else {
        otherTotal += sorted[i].value;
      }
    }
    if (otherTotal > 0) {
      final ratio = total > 0 ? otherTotal / total : 0.0;
      items.add(_CategoryItem('Diğer', ratio, colors[4]));
    }
    return items;
  }

  List<_MonthPoint> _buildMonthlyTrend(List<TransactionEntry> transactions) {
    final now = DateTime.now();
    const monthLabels = [
      'Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz',
      'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara',
    ];
    final demo = [18500.0, 20100.0, 17800.0, 22400.0, 19600.0, 18450.0];

    // Gerçek veri
    final result = <_MonthPoint>[];
    for (int i = 5; i >= 0; i--) {
      final month = DateTime(now.year, now.month - i, 1);
      final total = transactions
          .where((t) => t.date.year == month.year && t.date.month == month.month)
          .fold(0.0, (s, t) => s + t.amount);
      result.add(_MonthPoint(monthLabels[month.month - 1], total, i == 0));
    }

    // Demo yoksa
    final hasData = result.any((p) => p.amount > 0);
    if (!hasData) {
      for (int i = 0; i < result.length; i++) {
        result[i] = _MonthPoint(result[i].label, demo[i], result[i].isCurrent);
      }
    }
    return result;
  }

  List<_Insight> _buildInsights(CapitalState state, bool isSafe) {
    final impulseCount = state.recentTransactions
        .where((t) => t.date.hour >= 0 && t.date.hour < 5)
        .length;

    return [
      _Insight(
        icon: Icons.restaurant_outlined,
        title: 'Yemek & Dışarıda Yeme',
        badge: 'Tasarruf',
        badgeGreen: true,
        body:
            'Bu ay bütçenin %15 altındasınız. Planlanan limitin ₺750 altında kaldınız.',
      ),
      _Insight(
        icon: Icons.savings_outlined,
        title: 'Tasarruf Oranı',
        badge: 'Hedef Aşımı',
        badgeGreen: false,
        body:
            "Gelirinizin %32'sini birikime ayırdınız. Belirlediğiniz %25 hedefini aştınız.",
      ),
      if (impulseCount > 0)
        _Insight(
          icon: Icons.nights_stay_outlined,
          title: 'Gece Yarısı Harcamaları',
          badge: 'Uyarı',
          badgeGreen: false,
          body:
              'Son 30 günde gece 00:00-05:00 arası $impulseCount dürtüsel harcama tespit edildi. Planlı alışveriş hedeflerin.',
        ),
      _Insight(
        icon: Icons.subscriptions_outlined,
        title: 'Abonelik Optimizasyonu',
        badge: 'İpucu',
        badgeGreen: true,
        body:
            'Bazı abonelikleri aktif kullanmıyor olabilirsiniz. İptal ederek aylık tasarruf sağlayabilirsiniz.',
      ),
    ];
  }
}

// ── Veri sınıfları ────────────────────────────────────────────────────────────

class _CategoryItem {
  final String name;
  final double ratio;
  final Color color;
  const _CategoryItem(this.name, this.ratio, this.color);
}

class _MonthPoint {
  final String label;
  final double amount;
  final bool isCurrent;
  const _MonthPoint(this.label, this.amount, this.isCurrent);
}

class _Insight {
  final IconData icon;
  final String title;
  final String badge;
  final bool badgeGreen;
  final String body;
  const _Insight({
    required this.icon,
    required this.title,
    required this.badge,
    required this.badgeGreen,
    required this.body,
  });
}

// ── 1. Dönem Seçici ───────────────────────────────────────────────────────────

class _PeriodSelector extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(_periodProvider);

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(50),
      ),
      child: Row(
        children: [
          _PeriodBtn(
            label: 'Bu Ay',
            period: _Period.month,
            selected: selected == _Period.month,
            onTap: () => ref.read(_periodProvider.notifier).state = _Period.month,
          ),
          _PeriodBtn(
            label: 'Son 3 Ay',
            period: _Period.quarter,
            selected: selected == _Period.quarter,
            onTap: () =>
                ref.read(_periodProvider.notifier).state = _Period.quarter,
          ),
          _PeriodBtn(
            label: 'Yıllık',
            period: _Period.year,
            selected: selected == _Period.year,
            onTap: () =>
                ref.read(_periodProvider.notifier).state = _Period.year,
          ),
        ],
      ),
    );
  }
}

class _PeriodBtn extends StatelessWidget {
  final String label;
  final _Period period;
  final bool selected;
  final VoidCallback onTap;

  const _PeriodBtn({
    required this.label,
    required this.period,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? AppColors.surfaceContainerLowest : Colors.transparent,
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
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.3,
              color: selected ? AppColors.onSurface : AppColors.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

// ── 2. Harcama Hero Kartı ─────────────────────────────────────────────────────

class _SpendingHeroCard extends StatelessWidget {
  final double totalSpend;
  final double diff;
  final double dailyAvg;
  final double budgetTarget;
  final _Period period;

  const _SpendingHeroCard({
    required this.totalSpend,
    required this.diff,
    required this.dailyAvg,
    required this.budgetTarget,
    required this.period,
  });

  @override
  Widget build(BuildContext context) {
    final periodLabel = period == _Period.month
        ? 'Bu Ayki Harcama'
        : period == _Period.quarter
            ? '3 Aylık Harcama'
            : 'Yıllık Harcama';

    final isBetter = diff > 0;
    final diffText = CalculationUtils.formatCurrency(diff.abs());

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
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
          // Başlık + rozet
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                periodLabel.toUpperCase(),
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.8,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isBetter
                      ? AppColors.secondaryFixed.withValues(alpha: 0.5)
                      : AppColors.errorContainer.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isBetter ? Icons.trending_down : Icons.trending_up,
                      size: 14,
                      color: isBetter
                          ? AppColors.onSecondaryContainer
                          : AppColors.error,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      isBetter ? '-%8.4' : '+%8.4',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: isBetter
                            ? AppColors.onSecondaryContainer
                            : AppColors.error,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Büyük tutar
          Text(
            CalculationUtils.formatCurrency(totalSpend),
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 32,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.8,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 4),

          // Karşılaştırma metni
          RichText(
            text: TextSpan(
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.onSurfaceVariant,
              ),
              children: [
                const TextSpan(text: 'Geçen aya kıyasla '),
                TextSpan(
                  text: '$diffText ${isBetter ? 'daha az' : 'daha fazla'}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.onSurface,
                  ),
                ),
                const TextSpan(text: ' harcadınız.'),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Alt istatistikler
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.secondary,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Günlük Ort: ${CalculationUtils.formatCurrency(dailyAvg)}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              Text(
                'Hedef: ${CalculationUtils.formatCurrency(budgetTarget > 0 ? budgetTarget : 22000)}',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurfaceVariant,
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

class _CategoryBreakdownCard extends StatelessWidget {
  final List<_CategoryItem> categories;
  const _CategoryBreakdownCard({required this.categories});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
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
          // Başlık
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    'Harcama Dağılımı',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: AppColors.onSurface,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'KATEGORİYE GÖRE BÜTÇE',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const Icon(
                Icons.donut_small_outlined,
                size: 22,
                color: AppColors.onSurfaceVariant,
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Segmented Bar
          _SegmentedBar(categories: categories),
          const SizedBox(height: 16),

          // Kategori Listesi
          ...categories.map((cat) => _CategoryRow(item: cat)),
        ],
      ),
    );
  }
}

class _SegmentedBar extends StatelessWidget {
  final List<_CategoryItem> categories;
  const _SegmentedBar({required this.categories});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        height: 12,
        child: Row(
          children: categories.map((cat) {
            return Flexible(
              flex: (cat.ratio * 100).round().clamp(1, 100),
              child: Container(color: cat.color),
            );
          }).toList(),
        ),
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  final _CategoryItem item;
  const _CategoryRow({required this.item});

  @override
  Widget build(BuildContext context) {
    final pct = (item.ratio * 100).round();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: item.color,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              item.name,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.onSurface,
              ),
            ),
          ),
          // Tutar (gerçek hesaplamayla demo)
          Text(
            CalculationUtils.formatCurrency(item.ratio * 18450),
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 36,
            child: Text(
              '%$pct',
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── 4. Aylık Trend (Line Chart) ───────────────────────────────────────────────

class _MonthlyTrendCard extends StatelessWidget {
  final List<_MonthPoint> monthlyData;
  const _MonthlyTrendCard({required this.monthlyData});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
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
          // Başlık
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    'Aylık Harcama Eğilimi',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: AppColors.onSurface,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'SON 6 AY',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              Row(
                children: const [
                  Icon(Icons.calendar_today_outlined,
                      size: 16, color: AppColors.onSurfaceVariant),
                  SizedBox(width: 4),
                  Text(
                    'Oca - Haz',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Line Chart
          SizedBox(
            height: 144,
            width: double.infinity,
            child: CustomPaint(
              painter: _LineChartPainter(data: monthlyData),
            ),
          ),
          const SizedBox(height: 8),

          // Ay etiketleri
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: monthlyData.map((p) {
              return Text(
                p.label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: p.isCurrent ? FontWeight.w700 : FontWeight.w500,
                  color: p.isCurrent
                      ? AppColors.onSurface
                      : AppColors.onSurfaceVariant,
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

// ── Line Chart CustomPainter ──────────────────────────────────────────────────

class _LineChartPainter extends CustomPainter {
  final List<_MonthPoint> data;
  const _LineChartPainter({required this.data});

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;

    final maxY = data.map((d) => d.amount).fold(0.0, max);
    final minY = data.map((d) => d.amount).fold(double.infinity, min);
    final range = maxY - minY;

    // Koordinat hesapla
    final points = <Offset>[];
    for (int i = 0; i < data.length; i++) {
      final x = size.width * i / (data.length - 1);
      final normalizedY = range > 0 ? (data[i].amount - minY) / range : 0.5;
      final y = size.height * 0.9 - normalizedY * size.height * 0.8;
      points.add(Offset(x, y));
    }

    // Ortalama yatay kesikli çizgi
    final avgY =
        points.map((p) => p.dy).fold(0.0, (s, y) => s + y) / points.length;
    final dashPaint = Paint()
      ..color = AppColors.surfaceContainer
      ..strokeWidth = 1;
    double dashX = 0;
    while (dashX < size.width) {
      canvas.drawLine(Offset(dashX, avgY), Offset(dashX + 4, avgY), dashPaint);
      dashX += 7;
    }

    // Alan dolgusu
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
        AppColors.onSurface.withValues(alpha: 0.06),
        AppColors.onSurface.withValues(alpha: 0.00),
      ],
    );
    canvas.drawPath(
      areaPath,
      Paint()
        ..shader = areaGradient.createShader(
          Rect.fromLTWH(0, 0, size.width, size.height),
        ),
    );

    // Ana çizgi (cubic bezier)
    final linePath = Path()..moveTo(points.first.dx, points.first.dy);
    for (int i = 1; i < points.length; i++) {
      final prev = points[i - 1];
      final curr = points[i];
      final cpX = (prev.dx + curr.dx) / 2;
      linePath.cubicTo(cpX, prev.dy, cpX, curr.dy, curr.dx, curr.dy);
    }

    final linePaint = Paint()
      ..color = AppColors.onSurface
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    canvas.drawPath(linePath, linePaint);

    // Noktalar
    for (int i = 0; i < points.length; i++) {
      final p = points[i];
      final isLast = i == points.length - 1;

      if (isLast) {
        // Son nokta: dolgulu siyah daire
        canvas.drawCircle(p, 5, Paint()..color = AppColors.onSurface);
        canvas.drawCircle(
          p,
          3,
          Paint()..color = Colors.white,
        );
      } else {
        // Diğer noktalar: beyaz içi, siyah çemberi
        canvas.drawCircle(p, 4, Paint()..color = Colors.white);
        canvas.drawCircle(
          p,
          4,
          Paint()
            ..color = AppColors.onSurface
            ..strokeWidth = 2
            ..style = PaintingStyle.stroke,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_LineChartPainter old) => old.data != data;
}

// ── 5. Burn Rate Kartı ────────────────────────────────────────────────────────

class _BurnRateCard extends ConsumerWidget {
  final double monthsLeft;
  final bool isSafe;

  const _BurnRateCard({required this.monthsLeft, required this.isSafe});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final burnPercent = (monthsLeft / 12.0).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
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
          // Başlık
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.hourglass_bottom_outlined,
                  size: 20,
                  color: isSafe ? AppColors.secondary : AppColors.error,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      'Nakit Akışı & Burn Rate',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.onSurface,
                      ),
                    ),
                    Text(
                      'Mevcut harcama hızına göre',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isSafe
                      ? AppColors.secondaryFixed
                      : AppColors.errorContainer,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  isSafe ? 'GÜVENLİ' : 'RİSKLİ',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                    color: isSafe ? AppColors.secondary : AppColors.error,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Açıklama
          RichText(
            text: TextSpan(
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.onSurface,
                height: 1.5,
              ),
              children: [
                const TextSpan(text: 'Mevcut harcama hızıyla '),
                TextSpan(
                  text: '${monthsLeft.toStringAsFixed(0)} ay',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const TextSpan(text: ' yetecek nakitiniz var.'),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: burnPercent,
              minHeight: 10,
              backgroundColor: AppColors.surfaceContainerHigh,
              valueColor: AlwaysStoppedAnimation<Color>(
                isSafe ? AppColors.secondary : AppColors.error,
              ),
            ),
          ),
          const SizedBox(height: 6),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '0 Ay',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              Text(
                '12+ Ay',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurfaceVariant,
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

class _InsightsSection extends StatelessWidget {
  final List<_Insight> insights;
  const _InsightsSection({required this.insights});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Başlık
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Finansal İçgörüler',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: AppColors.onSurface,
              ),
            ),
            Text(
              'AKILLI ÖNERİ',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
                color: AppColors.secondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // İçgörü kartları
        ...insights.map((ins) => _InsightCard(insight: ins)),
      ],
    );
  }
}

class _InsightCard extends StatelessWidget {
  final _Insight insight;
  const _InsightCard({required this.insight});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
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
              color: AppColors.surfaceContainer,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(insight.icon, size: 20, color: AppColors.onSurface),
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
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.onSurface,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: insight.badgeGreen
                            ? AppColors.secondaryFixed.withValues(alpha: 0.4)
                            : AppColors.surfaceContainer,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        insight.badge,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: insight.badgeGreen
                              ? AppColors.onSecondaryContainer
                              : AppColors.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  insight.body,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.onSurfaceVariant,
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
