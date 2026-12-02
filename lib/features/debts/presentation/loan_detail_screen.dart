import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/app_colors.dart';
import 'widgets/loan_detail_models.dart';
import 'widgets/loan_detail_schedule_card.dart';
import 'widgets/loan_detail_simulation_card.dart';
import 'widgets/loan_detail_summary_cards.dart';

export 'widgets/loan_detail_models.dart' show LoanInfo;

// ═══════════════════════════════════════════════════════════
//  LOAN DETAIL SCREEN
// ═══════════════════════════════════════════════════════════
class LoanDetailScreen extends StatefulWidget {
  final LoanInfo loan;

  const LoanDetailScreen({super.key, required this.loan});

  @override
  State<LoanDetailScreen> createState() => _LoanDetailScreenState();
}

class _LoanDetailScreenState extends State<LoanDetailScreen> {
  // Simülasyon
  int _simIndex = 1; // 0=25K, 1=50K, 2=100K, 3=Özel
  final List<double> _presetAmounts = [25000, 50000, 100000];
  double _customAmount = 0;

  // Filtre
  LoanPlanFilter _filter = LoanPlanFilter.unpaid;

  // ── Computed ──────────────────────────────────────────────
  LoanInfo get loan => widget.loan;

  double get _simAmount =>
      _simIndex < 3 ? _presetAmounts[_simIndex] : _customAmount;

  double get _simSavings => _simAmount * 1.686;

  int get _simMonths {
    final m = (_simAmount / 8500).round();
    return m.clamp(1, 24);
  }

  double get _simMonthlyReduction => _simAmount * 0.0428;

  // ── Taksit listesi üretici ────────────────────────────────
  List<LoanInstallment> _generateInstallments() {
    final list = <LoanInstallment>[];
    var principal = loan.originalAmount;
    final rate = loan.monthlyInterestRate / 100;
    final now = DateTime.now();

    for (int i = 1; i <= loan.totalInstallments; i++) {
      final interestPart = principal * rate;
      final principalPart = loan.monthlyPayment - interestPart;
      final dueDate = DateTime(
        loan.startDate.year,
        loan.startDate.month + i - 1,
        loan.dueDayOfMonth,
      );
      principal -= principalPart.clamp(0, principal);

      list.add(
        LoanInstallment(
          number: i,
          date: dueDate,
          total: loan.monthlyPayment,
          principal: principalPart,
          interest: interestPart,
          paid: dueDate.isBefore(now) && i <= loan.paidInstallments,
        ),
      );
    }
    return list;
  }

  List<LoanInstallment> get _filteredInstallments {
    final all = _generateInstallments();
    switch (_filter) {
      case LoanPlanFilter.paid:
        return all.where((t) => t.paid).toList();
      case LoanPlanFilter.unpaid:
        return all.where((t) => !t.paid).toList();
      case LoanPlanFilter.all:
        return all;
    }
  }

  // ── Helpers ────────────────────────────────────────────────
  String _formatCurrency(double v) {
    if (v >= 1000000) {
      return '₺${(v / 1000000).toStringAsFixed(2).replaceAll('.', ',')} M';
    }
    final int intPart = v.truncate();
    final String decPart =
        ((v - intPart) * 100).round().toString().padLeft(2, '0');
    final parts = intPart.toString().split('');
    final buffer = StringBuffer('₺');
    for (int i = 0; i < parts.length; i++) {
      if (i > 0 && (parts.length - i) % 3 == 0) buffer.write('.');
      buffer.write(parts[i]);
    }
    buffer.write(',$decPart');
    return buffer.toString();
  }

  String _formatShortCurrency(double v) {
    if (v >= 1000) return '₺${(v / 1000).round()}K';
    return _formatCurrency(v);
  }

  String _formatDate(DateTime d) {
    const months = [
      '',
      'Ocak',
      'Şubat',
      'Mart',
      'Nisan',
      'Mayıs',
      'Haziran',
      'Temmuz',
      'Ağustos',
      'Eylül',
      'Ekim',
      'Kasım',
      'Aralık',
    ];
    return '${d.day} ${months[d.month]} ${d.year}';
  }

  // ═══════════════════════════════════════════════════════════
  //  BUILD
  // ═══════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final installments = _filteredInstallments;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(context),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          child: Column(
            children: [
              // 1. Hero – Kredi Özeti
              LoanHeroCard(loan: loan, formatCurrency: _formatCurrency),
              const SizedBox(height: 16),

              // 2. Sıradaki Taksit
              LoanNextInstallmentCard(
                loan: loan,
                formatCurrency: _formatCurrency,
                formatDate: _formatDate,
              ),
              const SizedBox(height: 16),

              // 3. Ara Ödeme Simülasyonu
              LoanSimulationCard(
                simIndex: _simIndex,
                presetAmounts: _presetAmounts,
                customAmount: _customAmount,
                simSavings: _simSavings,
                simMonths: _simMonths,
                simMonthlyReduction: _simMonthlyReduction,
                formatCurrency: _formatCurrency,
                formatShort: _formatShortCurrency,
                onSelect: (i) {
                  HapticFeedback.selectionClick();
                  setState(() => _simIndex = i);
                },
                onCustom: () => showLoanCustomExtraPaymentSheet(
                  context: context,
                  onApply: (v) {
                    setState(() {
                      _customAmount = v;
                      _simIndex = 3;
                    });
                  },
                ),
              ),
              const SizedBox(height: 16),

              // 4. Ödeme Takvimi
              LoanPaymentScheduleCard(
                loan: loan,
                filter: _filter,
                installments: installments,
                onFilterChange: (f) => setState(() => _filter = f),
                formatCurrency: _formatCurrency,
                formatDate: _formatDate,
              ),
              const SizedBox(height: 20),

              // 5. Alt Aksiyonlar
              const LoanBottomActions(),
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: AppColors.surface.withValues(alpha: 0.9),
      elevation: 0,
      scrolledUnderElevation: 1,
      shadowColor: AppColors.outlineVariant.withValues(alpha: 0.3),
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, size: 24, color: AppColors.onSurface),
        onPressed: () => Navigator.of(context).pop(),
        tooltip: 'Geri Dön',
      ),
      title: const Text(
        'Kredi Taksit Detayı',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: AppColors.onSurface,
        ),
      ),
      centerTitle: true,
      actions: [
        IconButton(
          icon: const Icon(
            Icons.download_outlined,
            size: 22,
            color: AppColors.onSurfaceVariant,
          ),
          onPressed: () {},
          tooltip: 'Paylaş / İndir',
        ),
        Padding(
          padding: const EdgeInsets.only(right: 12),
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
      ],
    );
  }
}
