import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/theme_colors.dart';
import '../../dashboard/providers/capital_provider.dart';
import '../../subscriptions/providers/subscriptions_provider.dart';
import '../../debts/providers/debts_provider.dart';
import '../providers/ai_advisor_provider.dart';

// ═══════════════════════════════════════════════════════════
//  AKILLI YAPAY ZEKA DANIŞMAN EKRANI
// ═══════════════════════════════════════════════════════════
class AiAdvisorScreen extends ConsumerStatefulWidget {
  const AiAdvisorScreen({super.key});

  @override
  ConsumerState<AiAdvisorScreen> createState() => _AiAdvisorScreenState();
}

class _AiAdvisorScreenState extends ConsumerState<AiAdvisorScreen> {
  final _inputCtrl = TextEditingController();

  static const List<String> _presetQuestions = [
    'Sermayemi nasıl 10 gün daha uzatırım?',
    'Bu ay en gereksiz harcamam neydi?',
    'Sigarayı bıraksam ne kadar tasarruf ederim?',
  ];

  @override
  void dispose() {
    _inputCtrl.dispose();
    super.dispose();
  }

  Color _accentPurple(BuildContext context) =>
      context.isDark ? AppColors.primaryLight : AppColors.primaryDark;

  Color _warningColor(BuildContext context) =>
      context.isDark ? AppColors.warning : const Color(0xFFB45309);

  @override
  Widget build(BuildContext context) {
    final aiState = ref.watch(aiAdvisorProvider);
    final accentPurple = _accentPurple(context);

    return Scaffold(
      backgroundColor: context.bgColor,
      appBar: AppBar(
        backgroundColor: context.bgColor,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.auto_awesome, color: accentPurple, size: 20),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                'Leita AI Asistan',
                style: TextStyle(color: context.textPrimary),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── AI Üst Banner ────────────────────────────
              _buildAiHeaderBanner(),
              const SizedBox(height: 16),

              // ── Bölüm 1: Finansal Check-up (Sağlık Skoru) ─
              _buildHealthScoreCard(context, aiState),
              const SizedBox(height: 24),

              // ── Bölüm 2: Akıllı İçgörüler Listesi ────────
              Row(
                children: [
                  Icon(
                    Icons.lightbulb_outline,
                    color: _warningColor(context),
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Akıllı İçgörüler & Anomaliler',
                      style: TextStyle(
                        color: context.textPrimary,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ...aiState.insights.map(
                (insight) => _buildInsightCard(context, insight),
              ),
              const SizedBox(height: 24),

              // ── Bölüm 3: Soru - Cevap Tavsiye Simülasyonu ─
              _buildChatSection(context),
            ],
          ),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────
  //  AI ÜST BANNER (GRADYAN ARKA PLANLI)
  // ─────────────────────────────────────────────────────────
  Widget _buildAiHeaderBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF1A1640),
            AppColors.primaryDark,
            Color(0xFF6D28D9),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.primaryLight.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primaryDark, Color(0xFF7C4DFF)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryDark.withValues(alpha: 0.4),
                  blurRadius: 12,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: const Icon(
              Icons.psychology,
              color: Colors.white,
              size: 30,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Leita AI - Finans Danışmanı',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  'Sermayeni, aboneliklerini ve harcama alışkanlıklarını 7/24 analiz eder.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 12,
                    height: 1.3,
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────
  //  BÖLÜM 1: SAĞLIK SKORU KARTI
  // ─────────────────────────────────────────────────────────
  Widget _buildHealthScoreCard(BuildContext context, AiAdvisorState aiState) {
    final score = aiState.healthScore;
    final Color scoreColor;
    if (score >= 80) {
      scoreColor = context.accentGreen;
    } else if (score >= 60) {
      scoreColor = _warningColor(context);
    } else {
      scoreColor = context.accentRed;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Icon(
                      Icons.shield_outlined,
                      color: _accentPurple(context),
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Sermaye Sağlık Skoru',
                        style: TextStyle(
                          color: context.textMuted,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                flex: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: scoreColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: scoreColor.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    aiState.scoreLabel,
                    style: TextStyle(
                      color: scoreColor,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Skor Rakamı & Bar
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      '$score',
                      style: TextStyle(
                        color: scoreColor,
                        fontSize: 38,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Flexible(
                      child: Text(
                        ' / 100',
                        style: TextStyle(
                          color: context.textMuted,
                          fontSize: 18,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                flex: 0,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Son Güncelleme',
                      style: TextStyle(
                        color: context.textMuted,
                        fontSize: 10,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '${aiState.lastUpdated.hour.toString().padLeft(2, '0')}:'
                      '${aiState.lastUpdated.minute.toString().padLeft(2, '0')}',
                      style: TextStyle(
                        color: context.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Progress Bar
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: score / 100.0,
              minHeight: 8,
              backgroundColor: context.surfaceLowColor,
              valueColor: AlwaysStoppedAnimation<Color>(scoreColor),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────
  //  BÖLÜM 2: İÇGÖRÜ KARTLARI
  // ─────────────────────────────────────────────────────────
  Widget _buildInsightCard(BuildContext context, AiInsight insight) {
    final Color badgeColor;
    final String badgeTitle;
    switch (insight.type) {
      case InsightType.good:
        badgeColor = context.accentGreen;
        badgeTitle = '🟢 İdeal';
        break;
      case InsightType.warning:
        badgeColor = _warningColor(context);
        badgeTitle = '🟡 Uyarı';
        break;
      case InsightType.anomaly:
        badgeColor = context.accentRed;
        badgeTitle = '🔴 Anomali';
        break;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: context.borderSubtle,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Emoji Dairesi
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: badgeColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Text(
              insight.iconEmoji,
              style: const TextStyle(fontSize: 20),
            ),
          ),
          const SizedBox(width: 12),

          // İçerik
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        insight.title,
                        style: TextStyle(
                          color: context.textPrimary,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      flex: 0,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: badgeColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          badgeTitle,
                          style: TextStyle(
                            color: badgeColor,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  insight.message,
                  style: TextStyle(
                    color: context.textMuted,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────
  //  BÖLÜM 3: CHAT / TAVSİYE SİMÜLASYONU
  // ─────────────────────────────────────────────────────────
  Widget _buildChatSection(BuildContext context) {
    final accentPurple = _accentPurple(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.chat_bubble_outline, color: accentPurple, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'AI Tavsiye & Soru Sor',
                  style: TextStyle(
                    color: context.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Aşağıdaki hızlı sorulardan birine tıkla veya kendi sorunu sor:',
            style: TextStyle(color: context.textMuted, fontSize: 12),
          ),
          const SizedBox(height: 14),

          // Hazır Çip Butonlar
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _presetQuestions.map((q) {
              return InkWell(
                onTap: () => _handleQuestionSubmit(q),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: context.surfaceLowColor,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: accentPurple.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.auto_awesome,
                        size: 13,
                        color: accentPurple,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          q,
                          style: TextStyle(
                            color: accentPurple,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),

          // Custom Input Box
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _inputCtrl,
                  style: TextStyle(color: context.textPrimary, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'Finansal tavsiye iste…',
                    hintStyle: TextStyle(color: context.textMuted),
                    filled: true,
                    fillColor: context.surfaceLowColor,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: context.borderSubtle),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: accentPurple),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.primaryDark,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.all(12),
                ),
                icon: const Icon(Icons.send, size: 18),
                onPressed: () {
                  if (_inputCtrl.text.trim().isNotEmpty) {
                    final q = _inputCtrl.text.trim();
                    _inputCtrl.clear();
                    _handleQuestionSubmit(q);
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _handleQuestionSubmit(String question) {
    final capital = ref.read(capitalProvider);
    final subState = ref.read(subscriptionsProvider);
    final debtState = ref.read(debtsProvider);

    final answer = AiQuestionAnswerService.getAnswerForPrompt(
      prompt: question,
      capital: capital,
      subState: subState,
      debtState: debtState,
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Sürükle çubuğu
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: sheetContext.borderSubtle,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Soru Başlığı
              Row(
                children: [
                  Icon(
                    Icons.auto_awesome,
                    color: _accentPurple(sheetContext),
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      question,
                      style: TextStyle(
                        color: sheetContext.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              Divider(color: sheetContext.borderSubtle, height: 24),

              // AI Yanıtı
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: sheetContext.surfaceLowColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: sheetContext.borderSubtle,
                  ),
                ),
                child: Text(
                  answer,
                  style: TextStyle(
                    color: sheetContext.textPrimary,
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
              ),
              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: sheetContext.primaryButtonBg,
                    foregroundColor: sheetContext.primaryButtonFg,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => Navigator.pop(sheetContext),
                  child: const Text('Anladım, Kapat'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
