import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/calculation_utils.dart';
import '../../dashboard/providers/capital_provider.dart';

// ─────────────────────────────────────────────────────────
//  Veri modeli — Aylık kıyaslama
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

// Kategori emoji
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

// ═══════════════════════════════════════════════════════════
//  ANA ANALİZ EKRANI — Akıllı Analiz (Stitch Design)
// ═══════════════════════════════════════════════════════════
class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(capitalProvider);
    final transactions = state.recentTransactions;

    // Burn-rate hesabı: mevcut harcama hızıyla kaç ay yeter?
    final dailyBurn = state.todaySpent > 0 ? state.todaySpent : state.baseDailyLimit;
    final monthsLeft = dailyBurn > 0
        ? (state.remainingCapital / (dailyBurn * 30)).clamp(0.0, 24.0)
        : 8.0; // demo
    final burnPercent = (monthsLeft / 12.0).clamp(0.0, 1.0);
    final isSafe = !state.isOverBudgetToday;

    // Son 6 ay harcama (demo/gerçek)
    final monthlyData = _buildMonthlyData(transactions);

    // AI insight için AI tavsiye listesi
    final aiAdvices = _buildAiAdvices(state);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(context),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Üst grid: Burn-Rate + Gece Yarısı ──────
              _BurnRateCard(
                monthsLeft: monthsLeft,
                burnPercent: burnPercent,
                isSafe: isSafe,
              ),
              const SizedBox(height: 16),
              _MidnightSpendingCard(),
              const SizedBox(height: 24),

              // ── Harcama Trendi Bar Grafik ────────────────
              _SpendingTrendCard(monthlyData: monthlyData),
              const SizedBox(height: 24),

              // ── Akıllı Tavsiyeler ───────────────────────
              _AiAdvicesCard(advices: aiAdvices),
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: AppColors.surface.withValues(alpha: 0.95),
      elevation: 0,
      scrolledUnderElevation: 1,
      shadowColor: AppColors.outlineVariant.withValues(alpha: 0.3),
      titleSpacing: 20,
      title: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.surfaceContainerHigh,
              border: Border.all(color: AppColors.outlineVariant, width: 1),
            ),
            child: const Icon(
              Icons.person,
              size: 18,
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: 8),
          const Text(
            'Akıllı Analiz',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.notifications_outlined),
          color: AppColors.onSurfaceVariant,
          onPressed: () {},
        ),
      ],
    );
  }

  /// Gerçek işlemlerden son 6 aylık veri üret
  List<_MonthBar> _buildMonthlyData(List<TransactionEntry> transactions) {
    final now = DateTime.now();
    final bars = <_MonthBar>[];
    const monthNames = [
      'Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz',
      'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara',
    ];

    // Son 6 ay
    for (int i = 5; i >= 0; i--) {
      final targetMonth = DateTime(now.year, now.month - i, 1);
      final total = transactions
          .where(
            (t) =>
                t.date.year == targetMonth.year &&
                t.date.month == targetMonth.month,
          )
          .fold(0.0, (sum, t) => sum + t.amount);

      bars.add(_MonthBar(
        label: monthNames[targetMonth.month - 1],
        amount: total,
        isCurrentMonth: i == 0,
      ));
    }

    // Eğer veri yoksa demo veri
    final hasAny = bars.any((b) => b.amount > 0);
    if (!hasAny) {
      final demoAmounts = [4200.0, 5500.0, 3500.0, 7000.0, 4500.0, 6000.0];
      for (int i = 0; i < bars.length; i++) {
        bars[i] = _MonthBar(
          label: bars[i].label,
          amount: demoAmounts[i],
          isCurrentMonth: bars[i].isCurrentMonth,
        );
      }
    }

    return bars;
  }

  List<_AiAdvice> _buildAiAdvices(CapitalState state) {
    return [
      _AiAdvice(
        icon: Icons.check_circle_outline,
        title: 'Abonelik Optimizasyonu',
        body:
            'Son 2 aydır kullanmadığınız 3 abonelik tespit edildi. İptal ederek aylık 450 ₺ tasarruf edebilirsiniz.',
      ),
      _AiAdvice(
        icon: Icons.lightbulb_outline,
        title: 'Yatırım Fırsatı',
        body:
            'Nakit rezervinizin bir kısmı vadesiz hesapta boşta bekliyor. Düşük riskli fonlara yönlendirerek değer kazanmasını sağlayabilirsiniz.',
      ),
      _AiAdvice(
        icon: Icons.trending_down,
        title: 'Dışarıda Yeme Hedefi',
        body:
            'Bu ay restoran harcamalarınız bütçenizin %15 üzerine çıktı. Kalan günlerde evde yemek oranını artırmayı deneyin.',
      ),
    ];
  }
}

// ─────────────────────────────────────────────────────────
//  Yardımcı veri sınıfları
// ─────────────────────────────────────────────────────────
class _MonthBar {
  final String label;
  final double amount;
  final bool isCurrentMonth;

  _MonthBar({
    required this.label,
    required this.amount,
    required this.isCurrentMonth,
  });
}

class _AiAdvice {
  final IconData icon;
  final String title;
  final String body;

  const _AiAdvice({
    required this.icon,
    required this.title,
    required this.body,
  });
}

// ═══════════════════════════════════════════════════════════
//  1. Burn-Rate Kart
// ═══════════════════════════════════════════════════════════
class _BurnRateCard extends StatelessWidget {
  final double monthsLeft;
  final double burnPercent;
  final bool isSafe;

  const _BurnRateCard({
    required this.monthsLeft,
    required this.burnPercent,
    required this.isSafe,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.surfaceVariant),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.hardEdge,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Üst renkli çizgi (gradient)
          Container(
            height: 4,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.secondary, AppColors.surfaceContainerHigh],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Başlık satırı
                Row(
                  children: [
                    // İkon
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: const Color(0xFFDAE2FD), // primary-fixed
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.hourglass_bottom,
                        size: 20,
                        color: Color(0xFF131B2E), // on-primary-fixed
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text(
                            'Nakit Akışı Durumu',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: AppColors.onSurface,
                            ),
                          ),
                          Text(
                            'Burn-Rate Analizi',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isSafe
                            ? AppColors.secondaryContainer
                            : AppColors.errorContainer,
                        borderRadius: BorderRadius.circular(9999),
                      ),
                      child: Text(
                        isSafe ? 'GÜVENLİ' : 'RİSKLİ',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.8,
                          color: isSafe
                              ? AppColors.onSecondaryContainer
                              : AppColors.error,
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
                      fontSize: 15,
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
                  borderRadius: BorderRadius.circular(9999),
                  child: LinearProgressIndicator(
                    value: burnPercent,
                    minHeight: 10,
                    backgroundColor: AppColors.surfaceVariant,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      isSafe ? AppColors.secondary : AppColors.error,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                // Alt etiketler
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '0 Ay',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      '12+ Ay',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  2. Gece Yarısı Harcamaları Kart
// ═══════════════════════════════════════════════════════════
class _MidnightSpendingCard extends StatelessWidget {
  const _MidnightSpendingCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.errorContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.2)),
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
                  color: AppColors.error,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.warning_outlined,
                  size: 20,
                  color: AppColors.onError,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Gece Yarısı Harcamaları',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF93000A), // on-error-container
                      ),
                    ),
                    Text(
                      'Alışılmadık Aktivite',
                      style: TextStyle(
                        fontSize: 13,
                        color: Color(0xAA93000A),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // İçerik kutusu
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: AppColors.error.withValues(alpha: 0.1),
              ),
            ),
            child: RichText(
              text: const TextSpan(
                style: TextStyle(
                  fontSize: 14,
                  color: Color(0xFF93000A),
                  height: 1.5,
                ),
                children: [
                  TextSpan(text: 'Son 30 günde saat '),
                  TextSpan(
                    text: '00:00 - 04:00',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  TextSpan(text: ' arası harcamalar '),
                  TextSpan(
                    text: '%20 arttı',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  TextSpan(
                    text:
                        '. Bu durum genellikle plansız harcamalara işaret eder.',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          // Detay butonu
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              foregroundColor: AppColors.error,
              side: const BorderSide(color: AppColors.error),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () {},
            child: const Text(
              'Detayları İncele',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  3. Harcama Trendi Bar Grafik
// ═══════════════════════════════════════════════════════════
class _SpendingTrendCard extends StatelessWidget {
  final List<_MonthBar> monthlyData;

  const _SpendingTrendCard({required this.monthlyData});

  @override
  Widget build(BuildContext context) {
    final maxAmount = monthlyData.map((b) => b.amount).fold(0.0, max);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.surfaceVariant),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Başlık + filtre
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Harcama Trendi',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurface,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Son 6 Ay',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Bar Grafik
          SizedBox(
            height: 160,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: monthlyData.map((bar) {
                final heightFraction =
                    maxAmount > 0 ? (bar.amount / maxAmount) : 0.0;
                // En yüksek bar kırmızı tonda, diğerleri mavi-gri
                final isHighest = bar.amount == maxAmount && maxAmount > 0;
                final barColor = isHighest
                    ? AppColors.errorContainer
                    : const Color(0xFFDAE2FD); // primary-fixed

                return _BarColumn(
                  label: bar.label,
                  heightFraction: heightFraction,
                  color: barColor,
                  amount: bar.amount,
                  isCurrentMonth: bar.isCurrentMonth,
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _BarColumn extends StatelessWidget {
  final String label;
  final double heightFraction;
  final Color color;
  final double amount;
  final bool isCurrentMonth;

  const _BarColumn({
    required this.label,
    required this.heightFraction,
    required this.color,
    required this.amount,
    required this.isCurrentMonth,
  });

  @override
  Widget build(BuildContext context) {
    const maxBarHeight = 120.0;

    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        // Tutar (küçük, üstte)
        if (heightFraction > 0.05)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              amount >= 1000
                  ? '${(amount / 1000).toStringAsFixed(0)}K'
                  : amount.toStringAsFixed(0),
              style: const TextStyle(
                fontSize: 9,
                color: AppColors.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        // Bar
        Container(
          width: 36,
          height: max(4.0, maxBarHeight * heightFraction),
          decoration: BoxDecoration(
            color: color,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(4),
              topRight: Radius.circular(4),
            ),
            border: isCurrentMonth
                ? Border.all(color: AppColors.secondary, width: 1.5)
                : null,
          ),
        ),
        const SizedBox(height: 6),
        // Ay etiketi
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.3,
            color: isCurrentMonth
                ? AppColors.secondary
                : AppColors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  4. Akıllı Tavsiyeler Kart
// ═══════════════════════════════════════════════════════════
class _AiAdvicesCard extends StatelessWidget {
  final List<_AiAdvice> advices;

  const _AiAdvicesCard({required this.advices});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF131B2E), // primary-container
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Başlık
          Row(
            children: const [
              Icon(
                Icons.auto_awesome,
                size: 22,
                color: AppColors.secondaryContainer,
              ),
              SizedBox(width: 10),
              Text(
                'Akıllı Tavsiyeler',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF7C839B), // on-primary-container
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Tavsiye listesi
          ...advices.map((advice) => _AdviceTile(advice: advice)),
        ],
      ),
    );
  }
}

class _AdviceTile extends StatelessWidget {
  final _AiAdvice advice;

  const _AdviceTile({required this.advice});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            advice.icon,
            size: 20,
            color: AppColors.secondaryContainer,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  advice.title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF7C839B), // on-primary-container
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  advice.body,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xAA7C839B),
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
