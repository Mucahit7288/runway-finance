import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/calculation_utils.dart';
import '../providers/capital_provider.dart';
import '../../transactions/presentation/add_transaction_screen.dart';
import '../../transactions/presentation/transaction_detail_screen.dart';
import '../../ai_advisor/presentation/ai_advisor_screen.dart';
import 'notifications_screen.dart';
import '../../auth/providers/auth_provider.dart';
import '../../../services/ai_vision_service.dart';
import '../../../widgets/sms_expense_prompt_dialog.dart';
import '../../../main.dart' show currentTabProvider, walletInitialSubTabProvider;

// ── Balance visibility provider ───────────────────────────────────────────────
final _balanceVisibleProvider = StateProvider<bool>((ref) => true);

/// Dashboard — LeitaWalleT Ana Sayfa
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final capitalState = ref.watch(capitalProvider);
    final capitalNotifier = ref.read(capitalProvider.notifier);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(context, ref, capitalNotifier),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Karşılama başlığı
              _GreetingSection(),
              const SizedBox(height: 16),

              // 2. Toplam Varlık Hero Kartı
              _TotalAssetCard(capitalState: capitalState),
              const SizedBox(height: 16),

              // 3. Hızlı Aksiyonlar
              _QuickActionsRow(
                capitalState: capitalState,
                capitalNotifier: capitalNotifier,
              ),
              const SizedBox(height: 16),

              // 4. Gelir & Gider ikili kartlar
              _IncomeExpenseRow(capitalState: capitalState),
              const SizedBox(height: 16),

              // 5. Aylık Bütçe Limiti + Sağlık Skoru
              _BudgetLimitCard(capitalState: capitalState),
              const SizedBox(height: 16),

              // 6. Burn Rate — Tükenme Hızı
              _BurnRateCard(capitalState: capitalState),
              const SizedBox(height: 16),

              // 7. Son İşlemler
              _RecentTransactionsSection(
                capitalState: capitalState,
                capitalNotifier: capitalNotifier,
              ),
              const SizedBox(height: 16),

              // 8. Akıllı İçgörü / Tasarruf Önerisi — tap → AiAdvisorScreen
              GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const AiAdvisorScreen(),
                    ),
                  );
                },
                child: _InsightCard(capitalState: capitalState),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(
    BuildContext context,
    WidgetRef ref,
    CapitalNotifier capitalNotifier,
  ) {
    return AppBar(
      backgroundColor: AppColors.surface.withValues(alpha: 0.92),
      elevation: 0,
      scrolledUnderElevation: 1,
      shadowColor: AppColors.outlineVariant.withValues(alpha: 0.3),
      titleSpacing: 20,
      title: const Text(
        'Ana Sayfa',
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: AppColors.onSurface,
        ),
      ),
      actions: [
        // Bildirimler
        IconButton(
          icon: const Icon(Icons.notifications_outlined, size: 22),
          color: AppColors.onSurfaceVariant,
          onPressed: () {
            HapticFeedback.selectionClick();
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const NotificationsScreen()),
            );
          },
        ),
        // Profil avatarı — Doğrudan Ayarlar (Settings) sekmesine geçiş
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: Builder(
            builder: (context) {
              final auth = ref.watch(authProvider);
              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  ref.read(currentTabProvider.notifier).state = 4;
                },
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.onSurface,
                    image: auth.hasProfileImage
                        ? DecorationImage(
                            image: FileImage(File(auth.profileImagePath!)),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: !auth.hasProfileImage
                      ? Center(
                          child: Text(
                            auth.initials,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        )
                      : null,
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

// ── 1. Karşılama Bölümü ───────────────────────────────────────────────────────

class _GreetingSection extends ConsumerWidget {
  const _GreetingSection();

  String _getTimeBasedGreeting(String userName) {
    final hour = DateTime.now().hour;
    final timeStr = (hour >= 6 && hour < 12)
        ? 'Günaydın'
        : (hour >= 12 && hour < 18)
            ? 'İyi Günler'
            : (hour >= 18 && hour < 22)
                ? 'İyi Akşamlar'
                : 'İyi Geceler';
    final trimmed = userName.trim();
    if (trimmed.isNotEmpty) {
      return '$timeStr, $trimmed 👋';
    }
    return '$timeStr 👋';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _getTimeBasedGreeting(auth.name),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  // Yeşil online nokta
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.secondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              const Text(
                'Finansal durumunuz kontrol altında.',
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        // Banka / Cüzdan ikonu — Doğrudan Cüzdan sekmesine geçiş
        GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            ref.read(currentTabProvider.notifier).state = 0;
          },
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.surfaceContainerHigh,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: const Icon(
              Icons.account_balance_outlined,
              size: 20,
              color: AppColors.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}

// ── 2. Toplam Varlık Hero Kartı ───────────────────────────────────────────────

class _TotalAssetCard extends ConsumerStatefulWidget {
  final CapitalState capitalState;
  const _TotalAssetCard({required this.capitalState});

  @override
  ConsumerState<_TotalAssetCard> createState() => _TotalAssetCardState();
}

class _TotalAssetCardState extends ConsumerState<_TotalAssetCard> {
  @override
  Widget build(BuildContext context) {
    final isVisible = ref.watch(_balanceVisibleProvider);
    final totalAsset = widget.capitalState.remainingCapital;
    // Aylık artış oranı — şimdilik sabit gösterim (gerçek hesap entegre edilecek)
    final monthlyGrowth = widget.capitalState.totalCapital > 0
        ? ((widget.capitalState.totalCapital - widget.capitalState.totalSpentAllTime) /
                widget.capitalState.totalCapital *
                100)
            .clamp(0, 99)
        : 0.0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Başlık + Gizle butonu
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'TOPLAM VARLIK',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.8,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              GestureDetector(
                onTap: () {
                  ref.read(_balanceVisibleProvider.notifier).state = !isVisible;
                },
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        isVisible ? 'Gizle' : 'Göster',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        isVisible ? Icons.visibility : Icons.visibility_off,
                        size: 14,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Bakiye + Rozet
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  isVisible
                      ? CalculationUtils.formatCurrency(totalAsset)
                      : '₺ ••••••••',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 32,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.8,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              // Aylık değişim rozeti (yalnızca sermaye tanımlıysa göster)
              if (widget.capitalState.totalCapital > 0)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.secondaryFixed,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.trending_up,
                        size: 14,
                        color: AppColors.onSurface,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '+%${monthlyGrowth.toStringAsFixed(1)} bu ay',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Kullanılabilir nakit ve yatırım portföyü',
            style: TextStyle(fontSize: 13, color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          // Sparkline mini grafik
          _SparklineChart(
            hasData: widget.capitalState.totalCapital > 0 ||
                widget.capitalState.recentTransactions.isNotEmpty,
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('1 ${_getMonthAbbr()}', style: const TextStyle(fontSize: 10, color: AppColors.onSurfaceVariant)),
              Text('10 ${_getMonthAbbr()}', style: const TextStyle(fontSize: 10, color: AppColors.onSurfaceVariant)),
              Text('20 ${_getMonthAbbr()}', style: const TextStyle(fontSize: 10, color: AppColors.onSurfaceVariant)),
              const Text('Bugün', style: TextStyle(fontSize: 10, color: AppColors.onSurfaceVariant)),
            ],
          ),
        ],
      ),
    );
  }

  String _getMonthAbbr() {
    const months = [
      'Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz',
      'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara',
    ];
    return months[DateTime.now().month - 1];
  }
}

// ── Sparkline SVG-benzeri çizgi grafik ───────────────────────────────────────

class _SparklineChart extends StatelessWidget {
  final bool hasData;
  const _SparklineChart({this.hasData = true});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: CustomPaint(
        painter: _SparklinePainter(hasData: hasData),
        child: Container(),
      ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  final bool hasData;
  _SparklinePainter({this.hasData = true});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = hasData ? AppColors.secondary : AppColors.outlineVariant.withValues(alpha: 0.4)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    if (!hasData) {
      canvas.drawLine(
        Offset(0, size.height * 0.7),
        Offset(size.width, size.height * 0.7),
        paint,
      );
      return;
    }

    // Verilere dayalı sparkline noktaları (0=sol, 1=sağ, Y=0 üst, 1 alt)
    final points = [
      Offset(0, size.height * 0.8),
      Offset(size.width * 0.22, size.height * 0.70),
      Offset(size.width * 0.44, size.height * 0.75),
      Offset(size.width * 0.60, size.height * 0.50),
      Offset(size.width * 0.75, size.height * 0.60),
      Offset(size.width * 0.88, size.height * 0.25),
      Offset(size.width, size.height * 0.15),
    ];

    final path = Path();
    path.moveTo(points.first.dx, points.first.dy);

    for (int i = 0; i < points.length - 1; i++) {
      final cp1 = Offset(
        (points[i].dx + points[i + 1].dx) / 2,
        points[i].dy,
      );
      final cp2 = Offset(
        (points[i].dx + points[i + 1].dx) / 2,
        points[i + 1].dy,
      );
      path.cubicTo(
        cp1.dx, cp1.dy,
        cp2.dx, cp2.dy,
        points[i + 1].dx, points[i + 1].dy,
      );
    }

    canvas.drawPath(path, paint);

    // Son nokta dairesi
    final dotPaint = Paint()
      ..color = AppColors.secondary
      ..style = PaintingStyle.fill;
    canvas.drawCircle(points.last, 3.5, dotPaint);
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) =>
      oldDelegate.hasData != hasData;
}

// ── 3. Hızlı Aksiyonlar ──────────────────────────────────────────────────────

class _QuickActionsRow extends ConsumerWidget {
  final CapitalState capitalState;
  final CapitalNotifier capitalNotifier;

  const _QuickActionsRow({
    required this.capitalState,
    required this.capitalNotifier,
  });

  Future<void> _handleAiScan(BuildContext context, WidgetRef ref) async {
    HapticFeedback.selectionClick();
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.outlineVariant,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Yapay Zeka & Otomasyon',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Harcamayı ekran görüntüsünden veya banka SMS bildiriminden içeri aktarın.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 20),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.document_scanner_outlined, color: AppColors.primary),
                  ),
                  title: const Text(
                    '📸 Galeriden Ekran Görüntüsü / Fiş Seç',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  subtitle: const Text(
                    'Gemini AI ile dekont, fiş veya mobil bankacılık görselini tara',
                    style: TextStyle(fontSize: 12),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickAndScanImage(context, ref);
                  },
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.sms_outlined, color: AppColors.secondary),
                  ),
                  title: const Text(
                    '📩 Banka SMS Metni Simüle Et / Panodan Oku',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  subtitle: const Text(
                    'Banka harcama bildirimini test et veya panodaki SMS\'i tara',
                    style: TextStyle(fontSize: 12),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    SmsExpensePromptDialog.showSimulationDialog(context);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickAndScanImage(BuildContext context, WidgetRef ref) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;

    if (!context.mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: Card(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Gemini AI ekran görüntüsünü inceliyor...'),
              ],
            ),
          ),
        ),
      ),
    );

    final apiKey = ref.read(authProvider).geminiApiKey;
    final res = await AiVisionService.instance.analyzeExpenseScreenshot(
      image: File(picked.path),
      apiKey: apiKey,
    );

    if (!context.mounted) return;
    Navigator.of(context).pop(); // dialog kapat

    final amt = (res['amount'] as num?)?.toDouble() ?? 0.0;
    final cat = res['category']?.toString();
    final title = res['title']?.toString();
    final bank = res['bankOrAccountName']?.toString();

    if (amt <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            res['note']?.toString().isNotEmpty == true
                ? res['note'].toString()
                : 'Tutar otomatik okunamadı, lütfen tutarı manuel girin.',
          ),
          backgroundColor: AppColors.error,
        ),
      );
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AddTransactionScreen(
          initialType: TxType.expense,
          initialAmount: amt > 0 ? amt : null,
          initialCategory: cat,
          initialNote: title,
          initialBankOrAccountName: bank,
        ),
        fullscreenDialog: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      children: [
        // Para Ekle (Gelir)
        Expanded(
          child: _QuickActionButton(
            label: 'Para Ekle',
            icon: Icons.add_circle_outline,
            isPrimary: true,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const AddTransactionScreen(
                  initialType: TxType.income,
                ),
                fullscreenDialog: true,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        // Gider Ekle
        Expanded(
          child: _QuickActionButton(
            label: 'Gider Ekle',
            icon: Icons.remove_circle_outline,
            isPrimary: false,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const AddTransactionScreen(
                  initialType: TxType.expense,
                ),
                fullscreenDialog: true,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        // Transfer
        Expanded(
          child: _QuickActionButton(
            label: 'Transfer',
            icon: Icons.swap_horiz,
            isPrimary: false,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const AddTransactionScreen(
                  initialType: TxType.transfer,
                ),
                fullscreenDialog: true,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        // ✨ AI Fiş / SMS Okut
        Expanded(
          child: _QuickActionButton(
            label: 'AI Fiş/SMS',
            icon: Icons.auto_awesome,
            isPrimary: false,
            onTap: () => _handleAiScan(context, ref),
          ),
        ),
      ],
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isPrimary;
  final VoidCallback onTap;

  const _QuickActionButton({
    required this.label,
    required this.icon,
    required this.isPrimary,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isPrimary
          ? AppColors.onSurface
          : AppColors.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: isPrimary ? Colors.white : AppColors.onSurface,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.3,
                    color: isPrimary ? Colors.white : AppColors.onSurface,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── 4. Gelir & Gider İkili Kartlar ───────────────────────────────────────────

class _IncomeExpenseRow extends StatelessWidget {
  final CapitalState capitalState;
  const _IncomeExpenseRow({required this.capitalState});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final monthlyExpense = capitalState.recentTransactions
        .where((t) =>
            t.date.year == now.year && t.date.month == now.month)
        .fold(0.0, (sum, t) => sum + t.amount);

    return Row(
      children: [
        // Gelir Kartı
        Expanded(
          child: _SummaryCard(
            label: 'GELİR',
            amount: capitalState.totalCapital,
            subLabel: capitalState.totalCapital > 0 ? 'Toplam sermaye' : '0,00 ₺',
            subColor: AppColors.secondary,
            iconBg: AppColors.secondaryFixed,
            iconColor: AppColors.onSurface,
            icon: Icons.arrow_downward,
          ),
        ),
        const SizedBox(width: 12),
        // Gider Kartı
        Expanded(
          child: _SummaryCard(
            label: 'GİDER',
            amount: monthlyExpense,
            subLabel: monthlyExpense > 0 ? 'Bu ay harcanan' : '0,00 ₺',
            subColor: AppColors.onSurfaceVariant,
            iconBg: AppColors.errorContainer,
            iconColor: AppColors.error,
            icon: Icons.arrow_upward,
          ),
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String label;
  final double amount;
  final String subLabel;
  final Color subColor;
  final Color iconBg;
  final Color iconColor;
  final IconData icon;

  const _SummaryCard({
    required this.label,
    required this.amount,
    required this.subLabel,
    required this.subColor,
    required this.iconBg,
    required this.iconColor,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.8,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: iconBg,
                ),
                child: Icon(icon, size: 16, color: iconColor),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            CalculationUtils.formatCurrency(amount),
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subLabel,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: subColor,
            ),
          ),
        ],
      ),
    );
  }
}

// ── 5. Aylık Bütçe Limiti + Sermaye Sağlık Skoru ─────────────────────────────

class _BudgetLimitCard extends ConsumerWidget {
  final CapitalState capitalState;
  const _BudgetLimitCard({required this.capitalState});

  void _showLimitsSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final dailyCtrl = TextEditingController(
            text: capitalState.dailySpendingLimit.toStringAsFixed(0));
        final monthlyCtrl = TextEditingController(
            text: capitalState.monthlySpendingLimit.toStringAsFixed(0));

        return SafeArea(
          child: Padding(
            padding: EdgeInsets.only(
              left: 24,
              right: 24,
              top: 20,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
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
                      color: AppColors.outlineVariant,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Bütçe & Harcama Limitleri',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Harcamalarınızı kontrol altında tutmak için günlük ve aylık limitlerinizi güncelleyin.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: dailyCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'Günlük Harcama Limiti (₺)',
                    hintText: '1000',
                    prefixIcon: const Icon(Icons.today_outlined),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: monthlyCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'Aylık Harcama Limiti (₺)',
                    hintText: '25000',
                    prefixIcon: const Icon(Icons.calendar_month_outlined),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.onSurface,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () {
                      final daily = double.tryParse(
                              dailyCtrl.text.replaceAll(',', '.')) ??
                          capitalState.dailySpendingLimit;
                      final monthly = double.tryParse(
                              monthlyCtrl.text.replaceAll(',', '.')) ??
                          capitalState.monthlySpendingLimit;
                      ref
                          .read(capitalProvider.notifier)
                          .setSpendingLimits(daily: daily, monthly: monthly);
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content:
                              Text('Harcama limitleri güncellendi! ✓'),
                          backgroundColor: AppColors.secondary,
                        ),
                      );
                    },
                    child: const Text('Limitleri Kaydet',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Color _progressColor(double progress) {
    if (progress >= 1.0) return AppColors.error;
    if (progress > 0.8) return AppColors.warning;
    return AppColors.secondary;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dailySpent = capitalState.todayTotalExpense;
    final dailyLimit = capitalState.dailySpendingLimit;
    final dailyPercent = capitalState.dailyLimitProgress;

    final monthlySpent = capitalState.currentMonthTotalExpense;
    final monthlyLimit = capitalState.monthlySpendingLimit;
    final monthlyPercent = capitalState.monthlyLimitProgress;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Başlık + Düzenle Butonu
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.surfaceContainer,
                ),
                child: const Icon(
                  Icons.donut_large,
                  size: 16,
                  color: AppColors.onSurface,
                ),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Bütçe & Limit Durumu',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              InkWell(
                onTap: () {
                  HapticFeedback.selectionClick();
                  _showLimitsSheet(context, ref);
                },
                borderRadius: BorderRadius.circular(6),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      Icon(Icons.tune, size: 14, color: AppColors.primary),
                      SizedBox(width: 4),
                      Text(
                        'Düzenle',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 1. GÜNLÜK LİMİT ÇUBUĞU
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: const [
                  Icon(Icons.today,
                      size: 14, color: AppColors.onSurfaceVariant),
                  SizedBox(width: 4),
                  Text(
                    'Günlük Limit',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.onSurface,
                    ),
                  ),
                ],
              ),
              Text(
                '${CalculationUtils.formatCurrency(dailySpent)} / ${CalculationUtils.formatCurrency(dailyLimit)}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: _progressColor(dailyPercent),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: dailyPercent.clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: AppColors.surfaceContainer,
              valueColor:
                  AlwaysStoppedAnimation<Color>(_progressColor(dailyPercent)),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '%${(dailyPercent * 100).toStringAsFixed(0)} harcandı',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: _progressColor(dailyPercent),
                ),
              ),
              Text(
                dailySpent > dailyLimit
                    ? '⚠️ ${CalculationUtils.formatCurrency(dailySpent - dailyLimit)} aşıldı'
                    : 'Kalan: ${CalculationUtils.formatCurrency(dailyLimit - dailySpent)}',
                style: TextStyle(
                  fontSize: 11,
                  color: dailySpent > dailyLimit
                      ? AppColors.error
                      : AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // 2. AYLIK LİMİT ÇUBUĞU
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: const [
                  Icon(Icons.calendar_month,
                      size: 14, color: AppColors.onSurfaceVariant),
                  SizedBox(width: 4),
                  Text(
                    'Aylık Limit',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.onSurface,
                    ),
                  ),
                ],
              ),
              Text(
                '${CalculationUtils.formatCurrency(monthlySpent)} / ${CalculationUtils.formatCurrency(monthlyLimit)}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: _progressColor(monthlyPercent),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: monthlyPercent.clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: AppColors.surfaceContainer,
              valueColor:
                  AlwaysStoppedAnimation<Color>(_progressColor(monthlyPercent)),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '%${(monthlyPercent * 100).toStringAsFixed(0)} harcandı',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: _progressColor(monthlyPercent),
                ),
              ),
              Text(
                monthlySpent > monthlyLimit
                    ? '⚠️ ${CalculationUtils.formatCurrency(monthlySpent - monthlyLimit)} aşıldı'
                    : 'Kalan: ${CalculationUtils.formatCurrency(monthlyLimit - monthlySpent)}',
                style: TextStyle(
                  fontSize: 11,
                  color: monthlySpent > monthlyLimit
                      ? AppColors.error
                      : AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── 6. Burn Rate — Tükenme Hızı Analizi ──────────────────────────────────────

class _BurnRateCard extends StatelessWidget {
  final CapitalState capitalState;
  const _BurnRateCard({required this.capitalState});

  @override
  Widget build(BuildContext context) {
    final burnPercent = capitalState.burnRatePercent.clamp(0.0, 1.5);
    final isOver = capitalState.isOverBudgetToday;
    final daysLeft = capitalState.daysLeftToTarget;
    final dailyLimit = capitalState.safeDailyLimit;
    final todaySpent = capitalState.todaySpent;
    final remaining = capitalState.remainingToday;

    // Tahmini tükenme tarihi
    String exhaustLabel;
    if (capitalState.totalCapital > 0 && todaySpent > 0) {
      final dailyAvg = todaySpent;
      final daysToEmpty = (capitalState.remainingCapital / dailyAvg).round();
      exhaustLabel = '$daysToEmpty gün sonra tükenebilir';
    } else {
      exhaustLabel = 'Harcama verisi bekleniyor';
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isOver
            ? AppColors.errorContainer.withValues(alpha: 0.6)
            : AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isOver
              ? AppColors.error.withValues(alpha: 0.3)
              : AppColors.surfaceVariant,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isOver ? Icons.local_fire_department : Icons.speed,
                size: 18,
                color: isOver ? AppColors.error : AppColors.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              Text(
                'Tükenme Hızı (Burn Rate)',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: isOver ? AppColors.error : AppColors.onSurface,
                ),
              ),
              const Spacer(),
              Text(
                isOver ? '🔴 Limit Aşıldı' : '🟢 Kontrol Altında',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _BurnStatItem(
                  label: 'Günlük Limit',
                  value: CalculationUtils.formatCurrency(dailyLimit),
                  color: AppColors.secondary,
                ),
              ),
              Expanded(
                child: _BurnStatItem(
                  label: 'Bugün Harcanan',
                  value: CalculationUtils.formatCurrency(todaySpent),
                  color: isOver ? AppColors.error : AppColors.onSurface,
                ),
              ),
              Expanded(
                child: _BurnStatItem(
                  label: 'Kalan Bugün',
                  value: CalculationUtils.formatCurrency(remaining),
                  color: remaining > 0 ? AppColors.secondary : AppColors.error,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Burn rate çubuğu
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: burnPercent.clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: AppColors.surfaceContainer,
              valueColor: AlwaysStoppedAnimation<Color>(
                isOver ? AppColors.error : AppColors.secondary,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.info_outline, size: 12, color: AppColors.onSurfaceVariant),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  exhaustLabel,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ),
              Text(
                '$daysLeft gün kaldı',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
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

class _BurnStatItem extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _BurnStatItem({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            color: AppColors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: color,
          ),
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

// ── 7. Son İşlemler ───────────────────────────────────────────────────────────

class _RecentTransactionsSection extends ConsumerWidget {
  final CapitalState capitalState;
  final CapitalNotifier capitalNotifier;

  const _RecentTransactionsSection({
    required this.capitalState,
    required this.capitalNotifier,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recent = capitalState.recentTransactions.take(5).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Başlık satırı
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                const Text(
                  'Son İşlemler',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const AddTransactionScreen(),
                      fullscreenDialog: true,
                    ),
                  ),
                  child: Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.surfaceContainerHigh,
                    ),
                    child: const Icon(
                      Icons.add,
                      size: 16,
                      color: AppColors.onSurface,
                    ),
                  ),
                ),
              ],
            ),
            TextButton(
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 0),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: () {
                ref.read(walletInitialSubTabProvider.notifier).state = 1;
                ref.read(currentTabProvider.notifier).state = 0;
              },
              child: Row(
                children: const [
                  Text(
                    'Tümünü Gör',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  Icon(
                    Icons.chevron_right,
                    size: 16,
                    color: AppColors.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        // İşlem listesi kartı
        Container(
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: recent.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Center(
                    child: Column(
                      children: [
                        Icon(
                          Icons.receipt_long_outlined,
                          size: 36,
                          color: AppColors.onSurfaceVariant,
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Henüz işlem yok.\nGider veya gelir ekle!',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.onSurfaceVariant,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: recent.asMap().entries.map((entry) {
                    final i = entry.key;
                    final tx = entry.value;
                    final isLast = i == recent.length - 1;
                    return _TransactionTile(tx: tx, isLast: isLast);
                  }).toList(),
                ),
        ),
      ],
    );
  }
}

class _TransactionTile extends StatelessWidget {
  final TransactionEntry tx;
  final bool isLast;

  const _TransactionTile({required this.tx, required this.isLast});

  IconData _iconForCategory(String category) {
    switch (category.toLowerCase()) {
      case 'yemek':
        return Icons.restaurant_outlined;
      case 'market':
      case 'alışveriş':
        return Icons.shopping_cart_outlined;
      case 'ulaşım':
        return Icons.directions_bus_outlined;
      case 'fatura':
        return Icons.bolt_outlined;
      case 'sağlık':
        return Icons.local_hospital_outlined;
      case 'eğlence':
        return Icons.celebration_outlined;
      case 'kahve':
        return Icons.coffee_outlined;
      case 'abonelik':
        return Icons.subscriptions_outlined;
      case 'sigara':
        return Icons.smoking_rooms_outlined;
      default:
        return Icons.receipt_outlined;
    }
  }

  String _formatTime(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inDays == 0) {
      return 'Bugün, ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } else if (diff.inDays == 1) {
      return 'Dün, ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } else {
      return '${dt.day} ${_monthName(dt.month)}, ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    }
  }

  String _monthName(int m) {
    const months = [
      '', 'Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz',
      'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara',
    ];
    return months[m];
  }

  @override
  Widget build(BuildContext context) {
    // Dürtüsel harcama tespiti: 00:00-05:00 arası gece işlem
    final isImpulsive = tx.date.hour >= 0 && tx.date.hour < 5;

    return Column(
      children: [
        InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => TransactionDetailScreen(transaction: tx),
              ),
            );
          },
          borderRadius: isLast
              ? const BorderRadius.only(
                  bottomLeft: Radius.circular(12),
                  bottomRight: Radius.circular(12),
                )
              : BorderRadius.zero,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                // İkon
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    _iconForCategory(tx.category),
                    size: 20,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 12),
                // Ad + zaman
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            tx.note ?? tx.category,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.onSurface,
                            ),
                          ),
                          if (isImpulsive) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 5, vertical: 1),
                              decoration: BoxDecoration(
                                color: AppColors.errorContainer,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                '🌙 Dürtüsel',
                                style: TextStyle(fontSize: 9, color: AppColors.error),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _formatTime(tx.date),
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                // Tutar
                Text(
                  '-${CalculationUtils.formatCurrency(tx.amount)}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (!isLast)
          const Divider(
            height: 1,
            indent: 66,
            endIndent: 0,
            color: AppColors.surfaceVariant,
          ),
      ],
    );
  }
}

// ── 8. Akıllı AI Finansal Analiz & Tavsiyeler ─────────────────────────────

class _InsightCard extends StatelessWidget {
  final CapitalState capitalState;
  const _InsightCard({required this.capitalState});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final monthlyExpense = capitalState.currentMonthTotalExpense;
    final monthlyLimit = capitalState.monthlySpendingLimit;
    final dailySpent = capitalState.todayTotalExpense;
    final dailyLimit = capitalState.dailySpendingLimit;

    // Dürtüsel harcama sayısı
    final impulsiveCount = capitalState.recentTransactions
        .where((t) => t.date.hour >= 0 && t.date.hour < 5)
        .length;

    // En çok harcanan kategori
    final catSums = <String, double>{};
    for (final tx in capitalState.recentTransactions) {
      if (tx.date.year == now.year && tx.date.month == now.month) {
        catSums[tx.category] = (catSums[tx.category] ?? 0.0) + tx.amount;
      }
    }
    String? topCategory;
    double topCategoryAmount = 0.0;
    catSums.forEach((cat, amt) {
      if (amt > topCategoryAmount) {
        topCategoryAmount = amt;
        topCategory = cat;
      }
    });

    String insightTitle;
    String insightBody;
    IconData insightIcon;
    Color insightColor;

    if (impulsiveCount > 0) {
      insightTitle = '🌙 Dürtüsel Gece Harcaması Uyarısı';
      insightBody =
          'Gece 00:00-05:00 saatleri arasında $impulsiveCount plansız harcama saptandı. Finansal disiplin ve bütçe dengesi için gece harcamalarını kısıtlamanızı öneririz.';
      insightIcon = Icons.nightlight_outlined;
      insightColor = AppColors.error;
    } else if (dailySpent >= dailyLimit) {
      insightTitle = '⚠️ Günlük Limit Aşıldı!';
      insightBody =
          'Bugün ${CalculationUtils.formatCurrency(dailySpent)} harcayarak ${CalculationUtils.formatCurrency(dailyLimit)} günlük limitinizi aştınız. Kalan harcamalarınızı yarına erteleyiniz.';
      insightIcon = Icons.warning_amber_rounded;
      insightColor = AppColors.error;
    } else if (dailySpent >= dailyLimit * 0.8) {
      insightTitle = '⚡ Günlük Limite Yaklaşıldı';
      insightBody =
          'Bugünkü harcamanız günlük limitin %${((dailySpent / dailyLimit) * 100).toStringAsFixed(0)}\'ine ulaştı. Kalan limit: ${CalculationUtils.formatCurrency(dailyLimit - dailySpent)}.';
      insightIcon = Icons.offline_bolt_outlined;
      insightColor = AppColors.warning;
    } else if (monthlyExpense >= monthlyLimit) {
      insightTitle = '🚨 Aylık Bütçe Limiti Aşıldı';
      insightBody =
          'Bu ayki toplam gideriniz (${CalculationUtils.formatCurrency(monthlyExpense)}), belirlediğiniz ${CalculationUtils.formatCurrency(monthlyLimit)} limitini aştı.';
      insightIcon = Icons.report_problem_outlined;
      insightColor = AppColors.error;
    } else if (topCategory != null && topCategoryAmount > 0) {
      insightTitle = '🤖 AI Kategori Analizi';
      insightBody =
          'Bu ay en çok "$topCategory" kategorisinde (${CalculationUtils.formatCurrency(topCategoryAmount)}) harcama yaptınız. Aylık bütçenizi korumak için bu kalemi dengeleyebilirsiniz.';
      insightIcon = Icons.auto_awesome;
      insightColor = AppColors.secondary;
    } else if (capitalState.totalCapital > 0 && monthlyExpense < capitalState.totalCapital * 0.5) {
      final savings = capitalState.totalCapital - monthlyExpense;
      insightTitle = '💡 Tasarruf Tavsiyesi';
      insightBody =
          'Bu ay planlanan bütçenin altındasınız. ${CalculationUtils.formatCurrency(savings)} tutarı birikim fonuna aktarabilirsiniz.';
      insightIcon = Icons.lightbulb_outline;
      insightColor = AppColors.secondary;
    } else {
      insightTitle = '🛡️ Finansal Sağlık İyi Durumda';
      insightBody =
          'Harcamalarınız günlük ve aylık limitler dahilinde dengeli seyrediyor. Akıllı bütçe takibine devam!';
      insightIcon = Icons.verified_user_outlined;
      insightColor = AppColors.secondary;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: insightColor.withValues(alpha: 0.25),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: insightColor.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(insightIcon, size: 18, color: insightColor),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  insightTitle,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.secondaryFixed,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text(
                  'AI TAVSİYE',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: AppColors.secondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            insightBody,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.onSurfaceVariant,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: const [
              Text(
                'AI Danışman ile Konuş',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
              SizedBox(width: 4),
              Icon(Icons.arrow_forward, size: 14, color: AppColors.primary),
            ],
          ),
        ],
      ),
    );
  }
}
