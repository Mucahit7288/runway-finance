import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/app_colors.dart';

// ═══════════════════════════════════════════════════════════
//  Veri Modelleri (yerel, provider bağımsız)
// ═══════════════════════════════════════════════════════════
class LoanInfo {
  final String bankName;
  final String loanType;
  final IconData icon;
  final double originalAmount;
  final double remainingAmount;
  final double monthlyPayment;
  final double monthlyInterestRate; // yüzde olarak: 2.89
  final int totalInstallments;
  final int paidInstallments;
  final int dueDayOfMonth; // her ayın kaçında
  final DateTime startDate;

  const LoanInfo({
    required this.bankName,
    required this.loanType,
    required this.icon,
    required this.originalAmount,
    required this.remainingAmount,
    required this.monthlyPayment,
    required this.monthlyInterestRate,
    required this.totalInstallments,
    required this.paidInstallments,
    required this.dueDayOfMonth,
    required this.startDate,
  });

  int get remainingInstallments => totalInstallments - paidInstallments;
  double get paidPercent => paidInstallments / totalInstallments;
  int get nextInstallmentNumber => paidInstallments + 1;

  DateTime get nextDueDate {
    final now = DateTime.now();
    var d = DateTime(now.year, now.month, dueDayOfMonth);
    if (d.isBefore(now)) {
      d = DateTime(now.year, now.month + 1, dueDayOfMonth);
    }
    return d;
  }

  int get daysUntilNext {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return nextDueDate.difference(today).inDays;
  }
}

// Taksit kalemi
class _Installment {
  final int number;
  final DateTime date;
  final double total;
  final double principal;
  final double interest;
  final bool paid;

  const _Installment({
    required this.number,
    required this.date,
    required this.total,
    required this.principal,
    required this.interest,
    required this.paid,
  });
}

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
  _PlanFilter _filter = _PlanFilter.unpaid;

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
  List<_Installment> _generateInstallments() {
    final list = <_Installment>[];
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

      list.add(_Installment(
        number: i,
        date: dueDate,
        total: loan.monthlyPayment,
        principal: principalPart,
        interest: interestPart,
        paid: dueDate.isBefore(now) && i <= loan.paidInstallments,
      ));
    }
    return list;
  }

  List<_Installment> get _filteredInstallments {
    final all = _generateInstallments();
    switch (_filter) {
      case _PlanFilter.paid:
        return all.where((t) => t.paid).toList();
      case _PlanFilter.unpaid:
        return all.where((t) => !t.paid).toList();
      case _PlanFilter.all:
        return all;
    }
  }

  // ── Helpers ────────────────────────────────────────────────
  String _formatCurrency(double v) {
    if (v >= 1000000) {
      return '₺${(v / 1000000).toStringAsFixed(2).replaceAll('.', ',')} M';
    }
    final int intPart = v.truncate();
    final String decPart = ((v - intPart) * 100).round().toString().padLeft(2, '0');
    // Binlik ayraç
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
      '', 'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
      'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık',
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
              _LoanHeroCard(loan: loan, formatCurrency: _formatCurrency),
              const SizedBox(height: 16),

              // 2. Sıradaki Taksit
              _NextInstallmentCard(loan: loan, formatCurrency: _formatCurrency, formatDate: _formatDate),
              const SizedBox(height: 16),

              // 3. Ara Ödeme Simülasyonu
              _SimulationCard(
                simIndex: _simIndex,
                presetAmounts: _presetAmounts,
                simSavings: _simSavings,
                simMonths: _simMonths,
                simMonthlyReduction: _simMonthlyReduction,
                formatCurrency: _formatCurrency,
                formatShort: _formatShortCurrency,
                onSelect: (i) {
                  HapticFeedback.selectionClick();
                  setState(() => _simIndex = i);
                },
                onCustom: () => _showCustomInput(),
              ),
              const SizedBox(height: 16),

              // 4. Ödeme Takvimi
              _PaymentScheduleCard(
                loan: loan,
                filter: _filter,
                installments: installments,
                onFilterChange: (f) => setState(() => _filter = f),
                formatCurrency: _formatCurrency,
                formatDate: _formatDate,
              ),
              const SizedBox(height: 20),

              // 5. Alt Aksiyonlar
              _BottomActions(),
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
          icon: const Icon(Icons.download_outlined, size: 22, color: AppColors.onSurfaceVariant),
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

  void _showCustomInput() {
    final ctrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: EdgeInsets.fromLTRB(
            24, 20, 24, MediaQuery.of(context).viewInsets.bottom + 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: AppColors.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const Text(
              'Özel Ara Ödeme Tutarı',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Ödeme simülasyonu için bir tutar girin.',
              style: TextStyle(fontSize: 13, color: AppColors.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: ctrl,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: false),
              decoration: InputDecoration(
                prefixText: '₺ ',
                hintText: '75.000',
                filled: true,
                fillColor: AppColors.surfaceContainerLow,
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
                  backgroundColor: AppColors.onSurface,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                onPressed: () {
                  final v = double.tryParse(
                      ctrl.text.replaceAll('.', '').replaceAll(',', '.'));
                  if (v != null && v > 0) {
                    setState(() {
                      _customAmount = v;
                      _simIndex = 3;
                    });
                  }
                  Navigator.pop(context);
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
}

enum _PlanFilter { all, paid, unpaid }

// ── 1. Hero Kart ──────────────────────────────────────────────────────────────

class _LoanHeroCard extends StatelessWidget {
  final LoanInfo loan;
  final String Function(double) formatCurrency;

  const _LoanHeroCard({required this.loan, required this.formatCurrency});

  @override
  Widget build(BuildContext context) {
    final pct = loan.paidPercent;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Banka + "Aktif Kredi" rozet
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(loan.icon, size: 18, color: AppColors.secondary),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      loan.bankName.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.8,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      loan.loanType,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.secondaryContainer,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Aktif Kredi',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.3,
                    color: AppColors.secondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Kalan Borç
          const Text(
            'Kalan Toplam Borç',
            style: TextStyle(fontSize: 13, color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(height: 4),
          RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: formatCurrency(loan.remainingAmount).replaceAll(',00', ''),
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 32,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -1.0,
                    color: AppColors.onSurface,
                  ),
                ),
                const TextSpan(
                  text: ',00',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w400,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Progress bar + etiketler
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '%${(pct * 100).toStringAsFixed(0)} Tamamlandı',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.secondary,
                ),
              ),
              Text(
                'Kalan ${loan.remainingInstallments} / ${loan.totalInstallments} Ay',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: pct,
              minHeight: 8,
              backgroundColor: AppColors.surfaceContainerHigh,
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.secondary),
            ),
          ),
          const SizedBox(height: 14),

          // 3-sütun grid
          Row(
            children: [
              Expanded(
                child: _GridStat(
                    label: 'Orijinal Tutar',
                    value: formatCurrency(loan.originalAmount)),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _GridStat(
                    label: 'Aylık Faiz',
                    value: '%${loan.monthlyInterestRate.toStringAsFixed(2).replaceAll('.', ',')}'),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _GridStat(
                    label: 'Aylık Taksit',
                    value: formatCurrency(loan.monthlyPayment)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GridStat extends StatelessWidget {
  final String label;
  final String value;

  const _GridStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.4,
              color: AppColors.onSurfaceVariant,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.onSurface,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

// ── 2. Sıradaki Taksit Kartı ──────────────────────────────────────────────────

class _NextInstallmentCard extends StatelessWidget {
  final LoanInfo loan;
  final String Function(double) formatCurrency;
  final String Function(DateTime) formatDate;

  const _NextInstallmentCard({
    required this.loan,
    required this.formatCurrency,
    required this.formatDate,
  });

  @override
  Widget build(BuildContext context) {
    final daysLeft = loan.daysUntilNext;
    final nextDate = loan.nextDueDate;
    final isUrgent = daysLeft <= 7;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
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
          // Başlık + Gün kaldı rozet
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isUrgent ? AppColors.error : AppColors.secondary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Sıradaki Taksit: ${loan.nextInstallmentNumber}. Taksit',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isUrgent
                      ? AppColors.errorContainer
                      : AppColors.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  daysLeft == 0
                      ? 'Bugün!'
                      : '$daysLeft Gün Kaldı',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isUrgent ? AppColors.error : AppColors.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Tutar + Öde butonu
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: formatCurrency(loan.monthlyPayment).replaceAll(',00', ''),
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 30,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.8,
                              color: AppColors.onSurface,
                            ),
                          ),
                          const TextSpan(
                            text: ',00',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w400,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Son Ödeme: ${formatDate(nextDate)}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Material(
                color: AppColors.onSurface,
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  onTap: () => HapticFeedback.lightImpact(),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 12),
                    child: const Text(
                      'Şimdi Öde',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Otomatik tahsilat banner
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: const [
                Icon(Icons.check_circle, size: 20, color: AppColors.secondary),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Vadesiz TL Hesabından otomatik olarak tahsil edilecektir.',
                    style: TextStyle(fontSize: 13, color: AppColors.onSurface),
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

// ── 3. Ara Ödeme Simülasyonu Kartı ───────────────────────────────────────────

class _SimulationCard extends StatelessWidget {
  final int simIndex;
  final List<double> presetAmounts;
  final double simSavings;
  final int simMonths;
  final double simMonthlyReduction;
  final String Function(double) formatCurrency;
  final String Function(double) formatShort;
  final ValueChanged<int> onSelect;
  final VoidCallback onCustom;

  const _SimulationCard({
    required this.simIndex,
    required this.presetAmounts,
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
        color: AppColors.surfaceContainerLowest,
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
          // Başlık
          Row(
            children: const [
              Icon(Icons.insights, size: 20, color: AppColors.secondary),
              SizedBox(width: 8),
              Text(
                'Ara Ödeme Simülasyonu',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Plan dışı ara ödeme ile toplam faiz yükünü ve vade süresini düşürün.',
            style: TextStyle(fontSize: 13, color: AppColors.onSurfaceVariant, height: 1.4),
          ),
          const SizedBox(height: 14),

          // Tutar seçici etiket
          const Text(
            'ÖDEME TUTARI SEÇİN',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.6,
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),

          // 4 çip (25K / 50K / 100K / Özel)
          Row(
            children: [
              ...List.generate(3, (i) {
                final selected = simIndex == i;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: i < 3 ? 8 : 0),
                    child: _SimChip(
                      label: '+${formatShort(presetAmounts[i])}',
                      isSelected: selected,
                      onTap: () => onSelect(i),
                    ),
                  ),
                );
              }),
              Expanded(
                child: _SimChip(
                  label: simIndex == 3 ? '+${formatShort(100)}' : 'Özel',
                  isSelected: simIndex == 3,
                  onTap: onCustom,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Sonuç Kartı
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                // Toplam tasarruf
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Tahmini Toplam Tasarruf:',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      child: Container(
                        key: ValueKey(simSavings),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.secondaryContainer,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          formatCurrency(simSavings),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.secondary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Vade Etkisi + Alternatif yan yana
                Row(
                  children: [
                    Expanded(
                      child: _SimResultCard(
                        icon: Icons.timelapse,
                        iconColor: AppColors.secondary,
                        labelCaps: 'VADE ETKİSİ',
                        headline: '$simMonths Ay Erken',
                        sub: '${28 - simMonths > 0 ? 28 - simMonths : 1} aya iner',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _SimResultCard(
                        icon: Icons.trending_down,
                        iconColor: AppColors.onSurfaceVariant,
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

          // Uygula butonu
          Material(
            color: AppColors.surfaceContainer,
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              onTap: () => HapticFeedback.lightImpact(),
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    Text(
                      'Bu Senaryoyu Seç & Ödemeye Geç',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.onSurface,
                      ),
                    ),
                    SizedBox(width: 6),
                    Icon(Icons.arrow_forward, size: 18, color: AppColors.onSurface),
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

class _SimChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _SimChip({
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
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.onSurface : AppColors.surfaceContainerLow,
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
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: isSelected ? Colors.white : AppColors.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

class _SimResultCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String labelCaps;
  final String headline;
  final String sub;

  const _SimResultCard({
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
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: iconColor),
              const SizedBox(width: 5),
              Text(
                labelCaps,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                  color: iconColor,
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
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.onSurface,
              ),
            ),
          ),
          Text(
            sub,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

// ── 4. Ödeme Takvimi Kartı ────────────────────────────────────────────────────

class _PaymentScheduleCard extends StatelessWidget {
  final LoanInfo loan;
  final _PlanFilter filter;
  final List<_Installment> installments;
  final ValueChanged<_PlanFilter> onFilterChange;
  final String Function(double) formatCurrency;
  final String Function(DateTime) formatDate;

  const _PaymentScheduleCard({
    required this.loan,
    required this.filter,
    required this.installments,
    required this.onFilterChange,
    required this.formatCurrency,
    required this.formatDate,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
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
        children: [
          // Başlık
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Ödeme Takvimi',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurface,
                ),
              ),
              Text(
                '${loan.totalInstallments} Taksit',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.4,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Filtre sekmeleri
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _FilterTab(
                    label: 'Tümü (${loan.totalInstallments})',
                    isSelected: filter == _PlanFilter.all,
                    onTap: () => onFilterChange(_PlanFilter.all),
                  ),
                ),
                Expanded(
                  child: _FilterTab(
                    label: 'Ödenen (${loan.paidInstallments})',
                    isSelected: filter == _PlanFilter.paid,
                    onTap: () => onFilterChange(_PlanFilter.paid),
                  ),
                ),
                Expanded(
                  child: _FilterTab(
                    label: 'Kalan (${loan.remainingInstallments})',
                    isSelected: filter == _PlanFilter.unpaid,
                    onTap: () => onFilterChange(_PlanFilter.unpaid),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Taksit listesi (max 8 göster, kaydırılabilir)
          ...installments.take(8).map((t) {
            final isNext = !t.paid && t.number == loan.nextInstallmentNumber;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: isNext
                  ? _NextInstallmentTile(
                      t: t, formatCurrency: formatCurrency, formatDate: formatDate)
                  : _PaidInstallmentTile(
                      t: t, formatCurrency: formatCurrency, formatDate: formatDate),
            );
          }),

          if (installments.length > 8)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: TextButton(
                onPressed: () {},
                child: Text(
                  '${installments.length - 8} taksit daha göster',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.secondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _FilterTab extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterTab({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.surfaceContainerLowest : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  )
                ]
              : null,
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
              color: isSelected ? AppColors.onSurface : AppColors.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

// Sıradaki taksit satırı (vurgulu)
class _NextInstallmentTile extends StatelessWidget {
  final _Installment t;
  final String Function(double) formatCurrency;
  final String Function(DateTime) formatDate;

  const _NextInstallmentTile({
    required this.t,
    required this.formatCurrency,
    required this.formatDate,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.onSurface,
                ),
                child: Center(
                  child: Text(
                    '${t.number}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  formatDate(t.date),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.errorContainer,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Sıradaki',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.error,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                formatCurrency(t.total),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onSurface,
                ),
              ),
              const Text(
                'Otomatik Tahsilat',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Anapara: ${formatCurrency(t.principal)}',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.2,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              Text(
                'Faiz + KKDF: ${formatCurrency(t.interest)}',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.2,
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

// Ödenmiş / Bekleyen taksit satırı
class _PaidInstallmentTile extends StatelessWidget {
  final _Installment t;
  final String Function(double) formatCurrency;
  final String Function(DateTime) formatDate;

  const _PaidInstallmentTile({
    required this.t,
    required this.formatCurrency,
    required this.formatDate,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.surfaceContainerHigh),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.surfaceContainer,
                ),
                child: Center(
                  child: Text(
                    '${t.number}',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  formatDate(t.date),
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              if (t.paid)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Icon(Icons.check_circle, size: 14, color: AppColors.secondary),
                    SizedBox(width: 4),
                    Text(
                      'Ödendi',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.secondary,
                      ),
                    ),
                  ],
                )
              else
                const Text(
                  'Bekliyor',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                formatCurrency(t.total),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurface,
                ),
              ),
              if (t.paid)
                TextButton.icon(
                  style: TextButton.styleFrom(
                    minimumSize: Size.zero,
                    padding: EdgeInsets.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () {},
                  icon: const Icon(Icons.receipt_long, size: 14, color: AppColors.secondary),
                  label: const Text(
                    'Makbuz',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.secondary,
                    ),
                  ),
                ),
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Anapara: ${formatCurrency(t.principal)}',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              Text(
                'Faiz: ${formatCurrency(t.interest)}',
                style: const TextStyle(
                  fontSize: 11,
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

// ── 5. Alt Aksiyon Butonları ──────────────────────────────────────────────────

class _BottomActions extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Ara Ödeme Yap
        Material(
          color: AppColors.onSurface,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: () => HapticFeedback.mediumImpact(),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Icons.payments_outlined, size: 20, color: Colors.white),
                  SizedBox(width: 8),
                  Text(
                    'Ara Ödeme Yap',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),

        // PDF İndir
        Material(
          color: AppColors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: () {},
            borderRadius: BorderRadius.circular(14),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Icons.description_outlined, size: 20, color: AppColors.onSurface),
                  SizedBox(width: 8),
                  Text(
                    'Ödeme Planını PDF İndir',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
