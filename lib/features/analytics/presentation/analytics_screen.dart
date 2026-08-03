import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/calculation_utils.dart';
import '../../../widgets/common_widgets.dart';
import '../../dashboard/providers/capital_provider.dart';

// ─────────────────────────────────────────────────────────
//  Kategori yardımcıları
// ─────────────────────────────────────────────────────────
String _emoji(String cat) {
  switch (cat) {
    case 'Yemek':
      return '🍔';
    case 'Ulaşım':
      return '🚌';
    case 'Sigara':
      return '🚬';
    case 'Alışveriş':
      return '🛒';
    case 'Eğlence':
      return '🎮';
    case 'Sağlık':
      return '🏥';
    case 'Fatura':
      return '📄';
    case 'Kahve':
      return '☕';
    default:
      return '📦';
  }
}

Color _catColor(String cat) {
  switch (cat) {
    case 'Yemek':
      return AppColors.categoryYemek;
    case 'Ulaşım':
      return AppColors.categoryUlasim;
    case 'Sigara':
      return AppColors.categorySigara;
    case 'Alışveriş':
      return AppColors.categoryAlisveris;
    case 'Eğlence':
      return AppColors.categoryEglence;
    case 'Sağlık':
      return AppColors.categorySaglik;
    case 'Fatura':
      return AppColors.categoryFatura;
    case 'Kahve':
      return const Color(0xFF8D6E63);
    default:
      return AppColors.categoryDiger;
  }
}

// ─────────────────────────────────────────────────────────
//  Geçen Ay Kıyaslaması veri modeli
// ─────────────────────────────────────────────────────────
class _MonthComparison {
  final String category;
  final double thisMonth;
  final double lastMonth;

  const _MonthComparison(this.category, this.thisMonth, this.lastMonth);

  double get changePct =>
      lastMonth == 0 ? 0 : ((thisMonth - lastMonth) / lastMonth * 100);
  bool get isUp => changePct > 0;
}

// ═══════════════════════════════════════════════════════════
//  ANA ANALİZ EKRANI
// ═══════════════════════════════════════════════════════════
/// Kategori dağılımı, sermaye tüketim hızı ve geçen ay
/// kıyaslamasını gösteren analiz ekranı.
class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(capitalProvider);
    final transactions = state.recentTransactions;
    final hasData = transactions.isNotEmpty;

    // ── Kategoriye göre harcama toplamları ───────────────
    final catSpending = <String, double>{};
    if (hasData) {
      for (final t in transactions) {
        catSpending[t.category] = (catSpending[t.category] ?? 0) + t.amount;
      }
    } else {
      catSpending.addAll({
        'Yemek': 2400,
        'Sigara': 1540,
        'Ulaşım': 680,
        'Alışveriş': 850,
        'Eğlence': 320,
        'Kahve': 480,
      });
    }
    final totalSpending =
        catSpending.values.fold<double>(0, (s, v) => s + v);

    return Scaffold(
      appBar: AppBar(title: const Text('Analiz')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Demo uyarısı
            if (!hasData) _buildDemoBanner(),

            // A — Pasta grafik
            _buildPieSection(catSpending, totalSpending),
            const SizedBox(height: 28),

            // B — Burn-down çizgi grafik
            _buildBurnDownSection(state, hasData),
            const SizedBox(height: 28),

            // C — Geçen ay kıyaslaması
            _buildComparisonSection(catSpending, hasData),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────
  //  DEMO BANNER
  // ─────────────────────────────────────────────────────────
  Widget _buildDemoBanner() {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.info.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.info.withValues(alpha: 0.3)),
      ),
      child: const Row(
        children: [
          Icon(Icons.info_outline, color: AppColors.info, size: 18),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Demo verileri gösteriliyor. Harcama ekledikçe '
              'gerçek analizler burada görünecek.',
              style: TextStyle(color: AppColors.info, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  //  A — KATEGORİ DAĞILIMI (DONUT PİE CHART)
  // ═══════════════════════════════════════════════════════════
  Widget _buildPieSection(
    Map<String, double> catSpending,
    double totalSpending,
  ) {
    // Sorted entries for consistent legend order
    final entries = catSpending.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final sections = entries.map((e) {
      final pct = totalSpending > 0 ? (e.value / totalSpending * 100) : 0.0;
      return PieChartSectionData(
        value: e.value,
        title: pct >= 6 ? '${pct.toStringAsFixed(0)}%' : '',
        color: _catColor(e.key),
        radius: 38,
        titleStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      );
    }).toList();

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(Icons.pie_chart_outline, 'Kategori Dağılımı'),
          const SizedBox(height: 20),

          // ── Donut grafik ──────────────────────────────
          SizedBox(
            height: 200,
            child: Stack(
              alignment: Alignment.center,
              children: [
                PieChart(
                  PieChartData(
                    sections: sections,
                    centerSpaceRadius: 55,
                    sectionsSpace: 3,
                    startDegreeOffset: -90,
                  ),
                ),
                // Ortadaki toplam tutar
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Toplam',
                      style: TextStyle(color: Colors.white54, fontSize: 11),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      CalculationUtils.formatCurrency(totalSpending),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // ── Lejant ────────────────────────────────────
          Wrap(
            spacing: 6,
            runSpacing: 8,
            children: entries.map((e) {
              final pct =
                  totalSpending > 0 ? (e.value / totalSpending * 100) : 0.0;
              return _legendItem(
                color: _catColor(e.key),
                label: '${_emoji(e.key)} ${e.key}',
                pct: pct,
                amount: e.value,
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _legendItem({
    required Color color,
    required String label,
    required double pct,
    required double amount,
  }) {
    return SizedBox(
      width: 155,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              '$label  ${pct.toStringAsFixed(0)}%',
              style: const TextStyle(color: Colors.white70, fontSize: 12),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  //  B — SERMAYE TÜKETİM HIZI (BURN-DOWN LİNE CHART)
  // ═══════════════════════════════════════════════════════════
  Widget _buildBurnDownSection(CapitalState state, bool hasData) {
    final totalDays = state.daysLeftToTarget;
    final capital = state.totalCapital;

    // ── İdeal çizgi (kesik çizgili — doğrusal) ──────────
    final idealSpots = <FlSpot>[
      FlSpot(0, capital),
      FlSpot(totalDays.toDouble(), 0),
    ];

    // ── Gerçek (veya demo) harcama çizgisi ──────────────
    final actualSpots = <FlSpot>[];
    if (hasData && state.totalSpentAllTime > 0) {
      // Basit iki noktalı gerçek hat
      actualSpots.add(FlSpot(0, capital));
      final estimatedDays =
          max(1, (totalDays - state.daysLeftToTarget).abs() + 1);
      actualSpots.add(
        FlSpot(estimatedDays.toDouble(), state.remainingCapital),
      );
    } else {
      // Demo: idealden %15 daha hızlı tüketim simülasyonu
      double val = capital;
      final idealDaily = capital / max(1, totalDays);
      final step = max(1, totalDays ~/ 12);
      for (int d = 0; d <= totalDays; d += step) {
        actualSpots.add(FlSpot(d.toDouble(), max(0, val)));
        val -= idealDaily * step * 1.15;
      }
      // Son noktayı eklememişsek ekle
      if (actualSpots.last.x < totalDays) {
        actualSpots.add(FlSpot(totalDays.toDouble(), max(0, val)));
      }
    }

    // ── AI yorumu ───────────────────────────────────────
    final insight = _aiInsight(state);

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(Icons.show_chart, 'Sermaye Tüketim Hızı'),
          const SizedBox(height: 4),
          Text(
            '${state.daysLeftToTarget} gün · '
            '${CalculationUtils.formatCurrency(state.remainingCapital)} kalan',
            style: const TextStyle(color: Colors.white38, fontSize: 12),
          ),
          const SizedBox(height: 16),

          // ── Çizgi grafik ──────────────────────────────
          SizedBox(
            height: 200,
            child: LineChart(
              LineChartData(
                minX: 0,
                maxX: totalDays.toDouble(),
                minY: 0,
                maxY: capital * 1.05,
                clipData: const FlClipData.all(),
                lineBarsData: [
                  // İdeal (düz kesik çizgi)
                  LineChartBarData(
                    spots: idealSpots,
                    isCurved: false,
                    color: Colors.white24,
                    barWidth: 2,
                    dashArray: [8, 5],
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(show: false),
                  ),
                  // Gerçek / demo
                  LineChartBarData(
                    spots: actualSpots,
                    isCurved: true,
                    curveSmoothness: 0.3,
                    color: AppColors.primary,
                    barWidth: 3,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        colors: [
                          AppColors.primary.withValues(alpha: 0.25),
                          AppColors.primary.withValues(alpha: 0.0),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                ],
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: max(1, totalDays / 5).roundToDouble(),
                      reservedSize: 28,
                      getTitlesWidget: (value, meta) {
                        if (value == meta.max || value == meta.min) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            '${value.toInt()}g',
                            style: const TextStyle(
                              color: Colors.white30,
                              fontSize: 10,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 42,
                      interval: capital / 4,
                      getTitlesWidget: (value, meta) {
                        if (value == meta.max) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: Text(
                            _formatK(value),
                            style: const TextStyle(
                              color: Colors.white30,
                              fontSize: 10,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: capital / 4,
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: Colors.white.withValues(alpha: 0.05),
                    strokeWidth: 1,
                  ),
                ),
                borderData: FlBorderData(show: false),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // ── Lejant çizgileri ──────────────────────────
          Row(
            children: [
              _chartLegendLine(Colors.white24, 'İdeal Tüketim', dashed: true),
              const SizedBox(width: 16),
              _chartLegendLine(AppColors.primary, 'Gerçek Harcama'),
            ],
          ),
          const SizedBox(height: 14),

          // ── AI Analiz Notu ────────────────────────────
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.cardDark,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.06),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('🤖', style: TextStyle(fontSize: 16)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    insight,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _chartLegendLine(Color color, String label, {bool dashed = false}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 20,
          height: 2,
          child: dashed
              ? CustomPaint(painter: _DashedLinePainter(color))
              : ColoredBox(color: color),
        ),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(color: Colors.white54, fontSize: 11)),
      ],
    );
  }

  String _aiInsight(CapitalState state) {
    if (state.totalSpentAllTime <= 0) {
      return 'Henüz harcama verisi yetersiz. Birkaç gün sonra '
          'detaylı burn-rate analizi burada görünecek.';
    }

    final dailyBurnRate = state.baseDailyLimit > 0
        ? state.totalSpentAllTime / max(1, state.totalSpentAllTime ~/ state.baseDailyLimit)
        : state.totalSpentAllTime.toDouble();

    if (dailyBurnRate <= 0) return '📊 Analiz hesaplanamadı.';

    final projectedDays = state.remainingCapital / dailyBurnRate;
    final diff = projectedDays - state.daysLeftToTarget;

    if (diff < -2) {
      return '⚠️ Mevcut harcama hızınla sermayen hedef tarihten '
          '${(-diff).round()} gün önce tükenebilir. '
          'Harcamalarını gözden geçirmeni öneriyoruz.';
    } else if (diff > 2) {
      return '✅ Harika gidiyorsun! Bu tempoyla sermayen hedef '
          'tarihten ${diff.round()} gün sonrasına kadar dayanabilir.';
    }
    return '👍 Harcama hızın ideal seviyede. Bu dengeyi korumaya devam et!';
  }

  // ═══════════════════════════════════════════════════════════
  //  C — GEÇEN AY KIYASLAMASI
  // ═══════════════════════════════════════════════════════════
  Widget _buildComparisonSection(
    Map<String, double> currentSpending,
    bool hasData,
  ) {
    // Demo kıyaslama verileri
    // TODO(drift): Gerçek veriler Drift'ten çekilecek
    const demoComparisons = [
      _MonthComparison('Yemek', 2400, 2030),
      _MonthComparison('Ulaşım', 680, 770),
      _MonthComparison('Sigara', 1540, 1430),
      _MonthComparison('Alışveriş', 850, 920),
      _MonthComparison('Eğlence', 320, 280),
      _MonthComparison('Kahve', 480, 510),
    ];

    final items = hasData
        ? currentSpending.entries.map((e) {
            // Geçen ay verisini %±5-20 sapma ile simüle et
            final rng = Random(e.key.hashCode);
            final factor = 0.8 + rng.nextDouble() * 0.4; // 0.8 – 1.2
            final lastMonth = e.value * factor;
            return _MonthComparison(e.key, e.value, lastMonth);
          }).toList()
        : demoComparisons;

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(Icons.compare_arrows, 'Geçen Ay Kıyaslaması'),
          const SizedBox(height: 4),
          const Text(
            'Kategorilere göre aylık değişim',
            style: TextStyle(color: Colors.white38, fontSize: 12),
          ),
          const SizedBox(height: 16),

          ...items.map((item) => _comparisonRow(item)),
        ],
      ),
    );
  }

  Widget _comparisonRow(_MonthComparison item) {
    final pct = item.changePct;
    final isUp = item.isUp;
    final changeColor = isUp ? AppColors.expense : AppColors.success;
    final arrow = isUp ? '▲' : '▼';
    final badge = isUp ? '🔴' : '🟢';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          // Emoji + kategori
          SizedBox(
            width: 32,
            child: Text(
              _emoji(item.category),
              style: const TextStyle(fontSize: 20),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.category,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Bu ay: ${CalculationUtils.formatCurrency(item.thisMonth)}  ·  '
                  'Geçen ay: ${CalculationUtils.formatCurrency(item.lastMonth)}',
                  style: const TextStyle(color: Colors.white38, fontSize: 11),
                ),
              ],
            ),
          ),

          // Yüzde rozeti
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: changeColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '$badge $arrow${pct.abs().toStringAsFixed(0)}%',
              style: TextStyle(
                color: changeColor,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────
  //  Ortak yardımcılar
  // ─────────────────────────────────────────────────────────
  Widget _sectionHeader(IconData icon, String title) {
    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: AppColors.primaryLight, size: 18),
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 17,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}

String _formatK(double value) {
  if (value >= 1000) return '${(value / 1000).toStringAsFixed(0)}K';
  return value.toStringAsFixed(0);
}

// ─────────────────────────────────────────────────────────
//  Kesik çizgi painter (lejant için)
// ─────────────────────────────────────────────────────────
class _DashedLinePainter extends CustomPainter {
  final Color color;
  _DashedLinePainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2;

    const dashW = 4.0;
    const gapW = 3.0;
    double x = 0;
    while (x < size.width) {
      canvas.drawLine(
        Offset(x, size.height / 2),
        Offset(min(x + dashW, size.width), size.height / 2),
        paint,
      );
      x += dashW + gapW;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
