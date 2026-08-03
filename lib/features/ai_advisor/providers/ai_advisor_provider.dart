import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../dashboard/providers/capital_provider.dart';
import '../../subscriptions/providers/subscriptions_provider.dart';
import '../../debts/providers/debts_provider.dart';

// ─────────────────────────────────────────────────────────
//  İçgörü Tipi
// ─────────────────────────────────────────────────────────
enum InsightType {
  good,    // 🟢 İyi Durum
  warning, // 🟡 Uyarı
  anomaly, // 🔴 Anomali / Dikkat
}

// ─────────────────────────────────────────────────────────
//  Akıllı İçgörü Modeli
// ─────────────────────────────────────────────────────────
class AiInsight {
  final String id;
  final String title;
  final String message;
  final InsightType type;
  final String iconEmoji;
  final String categoryName;

  const AiInsight({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.iconEmoji,
    required this.categoryName,
  });
}

// ─────────────────────────────────────────────────────────
//  AI Danışman State'i
// ─────────────────────────────────────────────────────────
class AiAdvisorState {
  final int healthScore; // 0 - 100
  final String scoreLabel; // "Mükemmel", "İyi", "Dikkat", "Kritik"
  final List<AiInsight> insights;
  final bool isAnalyzing;
  final DateTime lastUpdated;

  const AiAdvisorState({
    required this.healthScore,
    required this.scoreLabel,
    required this.insights,
    this.isAnalyzing = false,
    required this.lastUpdated,
  });
}

// ─────────────────────────────────────────────────────────
//  AI Danışman Provider
// ─────────────────────────────────────────────────────────
final aiAdvisorProvider = Provider<AiAdvisorState>((ref) {
  final capitalState = ref.watch(capitalProvider);
  final subState = ref.watch(subscriptionsProvider);
  final debtState = ref.watch(debtsProvider);

  // ── 1. SAĞLIK SKORU HESAPLAMA (0 - 100) ──────────────────
  int score = 100;

  // Harcama aşımı cezası
  if (capitalState.safeDailyLimit < 0) {
    score -= 40;
  } else if (capitalState.todaySpent > capitalState.safeDailyLimit) {
    final overPct =
        ((capitalState.todaySpent - capitalState.safeDailyLimit) /
                max(1, capitalState.safeDailyLimit)) *
            100;
    score -= min(30, (overPct / 3).round());
  }

  // Borç yükü cezası
  if (debtState.totalPayable > capitalState.remainingCapital * 0.3) {
    score -= 15;
  }

  // Ödenmemiş yakın abonelik cezası
  final upcomingSubs = subState.items
      .where((s) => s.isActive && !s.isPaidThisMonth && s.daysUntilPayment <= 5)
      .toList();
  if (upcomingSubs.isNotEmpty) {
    score -= (upcomingSubs.length * 5);
  }

  score = score.clamp(0, 100);

  String scoreLabel;
  if (score >= 85) {
    scoreLabel = 'Mükemmel 🌟';
  } else if (score >= 70) {
    scoreLabel = 'İyi 👍';
  } else if (score >= 50) {
    scoreLabel = 'Dikkat ⚠️';
  } else {
    scoreLabel = 'Kritik 🚨';
  }

  // ── 2. AKILLI İÇGÖRÜ KARTLARI ÜRETİMİ ─────────────────────
  final insights = <AiInsight>[];

  // (1) Burn-Rate / Sermaye Ömrü Analizi
  final remainingDays = capitalState.daysLeftToTarget;
  final usableCapital =
      capitalState.remainingCapital - capitalState.fixedMonthlyExpenses;
  final dailyLimit = capitalState.baseDailyLimit;

  if (usableCapital <= 0) {
    insights.add(
      const AiInsight(
        id: 'burn_critical',
        title: 'Sermaye Sınırı Aşıldı',
        message:
            'Kalan sermayen sabit giderlerini karşılamaya yetmeyebilir! Acil tasarruf moduna geçmelisin.',
        type: InsightType.anomaly,
        iconEmoji: '🚨',
        categoryName: 'Sermaye Tüketimi',
      ),
    );
  } else if (capitalState.todaySpent > dailyLimit * 1.2) {
    insights.add(
      AiInsight(
        id: 'burn_warning',
        title: 'Günlük Harcama Limiti Aşıldı',
        message:
            'Bugünkü harcaman (₺${capitalState.todaySpent.toStringAsFixed(0)}) güvenli limitinin %20 üzerinde. '
            'Hedef tarihe kadar paranın yetmesi için yarınki harcamanı kısmalısın.',
        type: InsightType.warning,
        iconEmoji: '⚡',
        categoryName: 'Burn-Rate',
      ),
    );
  } else {
    insights.add(
      AiInsight(
        id: 'burn_good',
        title: 'Sermaye Hızı İdeal',
        message:
            'Mevcut harcama hızıyla sermayen hedef tarihe ($remainingDays gün) rahatlıkla ulaşacak.',
        type: InsightType.good,
        iconEmoji: '🎯',
        categoryName: 'Burn-Rate',
      ),
    );
  }

  // (2) Anomali & Dürtüsel Harcama Tespiti
  final impulseTx = capitalState.recentTransactions.where((t) {
    return t.date.hour >= 0 && t.date.hour < 5;
  }).toList();

  if (impulseTx.isNotEmpty) {
    final totalImpulse = impulseTx.fold(0.0, (s, t) => s + t.amount);
    insights.add(
      AiInsight(
        id: 'impulse_detected',
        title: 'Gece Dürtüsel Harcama Tespiti',
        message:
            'Gece 00:00 - 05:00 saatleri arasında ${impulseTx.length} adet dürtüsel harcama (Toplam ₺${totalImpulse.toStringAsFixed(0)}) yapıldı ⚠️',
        type: InsightType.anomaly,
        iconEmoji: '🌙',
        categoryName: 'Anomali Tespiti',
      ),
    );
  }

  // (3) Kategori Uyarısı (Sigara & Kahve)
  final habitSpending = capitalState.recentTransactions
      .where((t) => t.category == 'Sigara' || t.category == 'Kahve')
      .fold(0.0, (s, t) => s + t.amount);

  if (habitSpending > 0) {
    final pctOfLimit = (habitSpending / max(1, dailyLimit * 7)) * 100;
    insights.add(
      AiInsight(
        id: 'category_habit',
        title: 'Alışkanlık Harcamaları Uyarısı',
        message:
            'Sigara ve kahve harcamaların haftalık harcama bütçenin %${pctOfLimit.toStringAsFixed(0)}\'ini kapsıyor 🚬☕',
        type: pctOfLimit > 30 ? InsightType.warning : InsightType.good,
        iconEmoji: '🚬',
        categoryName: 'Kategori Uyarısı',
      ),
    );
  }

  // (4) Sabit Gider & Bakiye Uyarısı
  if (upcomingSubs.isNotEmpty) {
    final totalUpcoming = upcomingSubs.fold(0.0, (s, i) => s + i.amount);
    insights.add(
      AiInsight(
        id: 'subs_upcoming',
        title: 'Ödeme Yaklaşan Sabit Giderler',
        message:
            'Önümüzdeki 5 gün içinde ${upcomingSubs.length} adet ödemen var (Toplam ₺${totalUpcoming.toStringAsFixed(0)}). '
            'Sermayende bu bakiyeyi rezerve tutmayı unutma.',
        type: InsightType.warning,
        iconEmoji: '🔔',
        categoryName: 'Sabit Gider Rezerve',
      ),
    );
  }

  return AiAdvisorState(
    healthScore: score,
    scoreLabel: scoreLabel,
    insights: insights,
    lastUpdated: DateTime.now(),
  );
});

// ─────────────────────────────────────────────────────────
//  Yapay Zeka Soru - Cevap Simülatörü Servisi
//  (İleride google_generative_ai Gemini API'sine bağlanacak)
// ─────────────────────────────────────────────────────────
class AiQuestionAnswerService {
  static String getAnswerForPrompt({
    required String prompt,
    required CapitalState capital,
    required SubscriptionsState subState,
    required DebtsState debtState,
  }) {
    final p = prompt.toLowerCase();

    if (p.contains('uzat') || p.contains('gün') || p.contains('10 gün')) {
      final dailyLimit = capital.baseDailyLimit;
      final targetSavings = dailyLimit * 10;
      return '🤖 **Sermayeni 10 Gün Daha Uzatma Planı:**\n\n'
          '1. Günlük harcama limitini **₺${(dailyLimit * 0.75).toStringAsFixed(0)}** seviyesine indir (%25 kısıntı).\n'
          '2. Düzensiz dışarıda yemek harcamalarını 3 gün ertele (Tahmini tasarruf: ₺${(targetSavings * 0.4).toStringAsFixed(0)}).\n'
          '3. Aboneliklerden 1 tanesini dondurarak toplamda **₺${targetSavings.toStringAsFixed(0)}** rezerve oluşturabilirsin.';
    }

    if (p.contains('gereksiz') || p.contains('harcama') || p.contains('en çok')) {
      final recent = capital.recentTransactions;
      if (recent.isEmpty) {
        return '🤖 Şu an kayda geçmiş belirgin bir gereksiz harcama tespiti yok. Harcama ekledikçe anomali analizi derinleşecek.';
      }
      final highest = recent.reduce((a, b) => a.amount > b.amount ? a : b);
      return '🤖 **En Yüksek Harcama Tespiti:**\n\n'
          'Son dönemdeki en yüksek tekil harcaman: **${highest.category}** (₺${highest.amount.toStringAsFixed(0)}).\n'
          'Bu harcama günlük bütçenin %${((highest.amount / max(1, capital.baseDailyLimit)) * 100).toStringAsFixed(0)}\'ini tüketti.';
    }

    if (p.contains('sigara') || p.contains('tasarruf') || p.contains('bırak')) {
      const cigaretteMonthly = 110.0 * 30; // 1 paket/gün hesabı
      final yearly = cigaretteMonthly * 12;
      return '🤖 **Sigara Tasarruf Analizi:**\n\n'
          '• Aylık Sigara Maliyeti: **₺${cigaretteMonthly.toStringAsFixed(0)}**\n'
          '• Yıllık Sigara Maliyeti: **₺${yearly.toStringAsFixed(0)}**\n\n'
          '💡 Sigarayı bıraktığında 1 yılda yeni bir teknolojik yatırım yapabilir veya sermayene %${((yearly / max(1, capital.totalCapital)) * 100).toStringAsFixed(0)} ek katkı sağlayabilirsin!';
    }

    // Genel fallback yanıtı
    return '🤖 **Leita AI Tavsiyesi:**\n\n'
        'Mevcut kalan sermayen **₺${capital.remainingCapital.toStringAsFixed(0)}**. '
        'Hedef tarihine **${capital.daysLeftToTarget} gün** var. '
        'Günlük güvenli harcama limitin **₺${capital.safeDailyLimit.toStringAsFixed(0)}**. '
        'Bu limiti aşmamak sermaye ömrünü koruyacaktır.';
  }
}
