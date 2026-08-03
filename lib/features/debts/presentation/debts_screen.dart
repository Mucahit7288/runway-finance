import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/calculation_utils.dart';
import '../../../widgets/common_widgets.dart';
import '../providers/debts_provider.dart';

// ─────────────────────────────────────────────────────────
//  Filtre Seçenekleri
// ─────────────────────────────────────────────────────────
enum DebtFilter { all, receivable, payable }

// ═══════════════════════════════════════════════════════════
//  ANA BORÇ / ALACAK EKRANI
// ═══════════════════════════════════════════════════════════
class DebtsScreen extends ConsumerStatefulWidget {
  const DebtsScreen({super.key});

  @override
  ConsumerState<DebtsScreen> createState() => _DebtsScreenState();
}

class _DebtsScreenState extends ConsumerState<DebtsScreen> {
  DebtFilter _filter = DebtFilter.all;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(debtsProvider);

    // Filtrelenmiş liste
    final filteredItems = state.items.where((d) {
      if (_filter == DebtFilter.receivable) return !d.isDebt;
      if (_filter == DebtFilter.payable) return d.isDebt;
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Borç & Alacak'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            tooltip: 'Yeni Kayıt Ekle',
            onPressed: () => _showAddDebtSheet(context),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // ── 1. Özet Kartları ──────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: _buildSummarySection(state),
            ),
            const SizedBox(height: 12),

            // ── 2. Filtreleme & Ekleme Başlığı ───────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  // Filtre Segmentleri
                  Expanded(
                    child: Container(
                      height: 38,
                      decoration: BoxDecoration(
                        color: AppColors.cardDark,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.08),
                        ),
                      ),
                      child: Row(
                        children: [
                          _filterSegment('Tümü', DebtFilter.all),
                          _filterSegment('Alacaklar', DebtFilter.receivable),
                          _filterSegment('Borçlar', DebtFilter.payable),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),

                  // Ekle Butonu
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      elevation: 0,
                    ),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text(
                      'Ekle',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    onPressed: () => _showAddDebtSheet(context),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            // ── 3. Liste veya Boş Durum ───────────────────
            Expanded(
              child: filteredItems.isEmpty
                  ? _buildEmptyState(context)
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      itemCount: filteredItems.length,
                      itemBuilder: (context, index) =>
                          _buildDebtCard(context, ref, filteredItems[index]),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────
  //  FİLTRE SEGMENT BUTONU
  // ─────────────────────────────────────────────────────────
  Widget _filterSegment(String label, DebtFilter filter) {
    final selected = _filter == filter;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _filter = filter),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected
                ? AppColors.primary.withValues(alpha: 0.3)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: selected
                ? Border.all(color: AppColors.primary.withValues(alpha: 0.5))
                : null,
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : Colors.white54,
              fontSize: 12,
              fontWeight: selected ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────
  //  ÖZET PANELİ
  // ─────────────────────────────────────────────────────────
  Widget _buildSummarySection(DebtsState state) {
    final isNetPositive = state.netBalance >= 0;

    return GlassCard(
      child: Column(
        children: [
          // Üst Sıra: Alacak vs Borç
          Row(
            children: [
              Expanded(
                child: _summaryMiniCard(
                  title: 'Toplam Alacak',
                  amount: state.totalReceivable,
                  color: AppColors.success,
                  icon: Icons.arrow_downward,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _summaryMiniCard(
                  title: 'Toplam Borç',
                  amount: state.totalPayable,
                  color: AppColors.expense,
                  icon: Icons.arrow_upward,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(color: Colors.white10, height: 1),
          const SizedBox(height: 10),

          // Alt Sıra: Net Durum
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.account_balance_wallet_outlined,
                    color: Colors.white60,
                    size: 18,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Net Durum',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              Text(
                '${isNetPositive ? '+' : ''}${CalculationUtils.formatCurrency(state.netBalance)}',
                style: TextStyle(
                  color: isNetPositive ? AppColors.success : AppColors.expense,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryMiniCard({
    required String title,
    required double amount,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 14),
              const SizedBox(width: 4),
              Text(
                title,
                style: const TextStyle(color: Colors.white60, fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            CalculationUtils.formatCurrency(amount),
            style: TextStyle(
              color: color,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────
  //  BORÇ / ALACAK KARTI
  // ─────────────────────────────────────────────────────────
  Widget _buildDebtCard(BuildContext context, WidgetRef ref, DebtItem item) {
    final isReceivable = !item.isDebt; // true: alacağım var (yeşil)
    final mainColor = isReceivable ? AppColors.success : AppColors.expense;
    final prefix = isReceivable ? '+' : '-';
    final days = item.daysUntilDue;

    String dateStatus = '';
    Color dateColor = Colors.white38;
    if (item.dueDate != null) {
      if (days == null) {
        dateStatus = '';
      } else if (days < 0) {
        dateStatus = 'Günü geçti ⚠️ (${days.abs()} gün önce)';
        dateColor = AppColors.warning;
      } else if (days == 0) {
        dateStatus = 'Son gün bugün! ⚠️';
        dateColor = AppColors.warning;
      } else {
        dateStatus = '$days gün kaldı';
        dateColor = Colors.white54;
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardDark.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: item.isSettled
              ? Colors.white10
              : mainColor.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Sol İkon (Alacak/Borç Rozeti)
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: item.isSettled
                      ? Colors.white10
                      : mainColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Icon(
                  isReceivable
                      ? Icons.call_received
                      : Icons.call_made,
                  color: item.isSettled ? Colors.white38 : mainColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),

              // Kişi adı & Etiket
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.personName,
                      style: TextStyle(
                        color: item.isSettled ? Colors.white38 : Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        decoration: item.isSettled
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: mainColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            isReceivable ? 'Alacak' : 'Borç',
                            style: TextStyle(
                              color: mainColor,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        if (item.note != null && item.note!.isNotEmpty) ...[
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              item.note!,
                              style: const TextStyle(
                                color: Colors.white38,
                                fontSize: 11,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),

              // Tutar
              Text(
                '$prefix${CalculationUtils.formatCurrency(item.amount)}',
                style: TextStyle(
                  color: item.isSettled ? Colors.white38 : mainColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  decoration:
                      item.isSettled ? TextDecoration.lineThrough : null,
                ),
              ),
            ],
          ),

          if (dateStatus.isNotEmpty || !item.isSettled) ...[
            const SizedBox(height: 10),
            const Divider(color: Colors.white10, height: 1),
            const SizedBox(height: 8),
            Row(
              children: [
                // Tarih Durumu
                if (dateStatus.isNotEmpty)
                  Row(
                    children: [
                      Icon(Icons.event, size: 14, color: dateColor),
                      const SizedBox(width: 4),
                      Text(
                        dateStatus,
                        style: TextStyle(color: dateColor, fontSize: 11),
                      ),
                    ],
                  ),

                const Spacer(),

                // WhatsApp / Hatırlat Butonu (Alacak durumunda)
                if (isReceivable && !item.isSettled) ...[
                  InkWell(
                    onTap: () => _simulateReminder(context, item.personName),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.success.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.send_outlined,
                            size: 12,
                            color: AppColors.success,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Hatırlat',
                            style: TextStyle(
                              color: AppColors.success,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],

                // Ödendi / Kapandı Butonu
                InkWell(
                  onTap: () {
                    ref.read(debtsProvider.notifier).toggleSettled(item.id);
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: item.isSettled
                          ? Colors.white10
                          : AppColors.primary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: item.isSettled
                            ? Colors.white24
                            : AppColors.primary.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          item.isSettled
                              ? Icons.undo
                              : Icons.check_circle_outline,
                          size: 13,
                          color: item.isSettled
                              ? Colors.white54
                              : AppColors.primaryLight,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          item.isSettled ? 'Aç' : 'Kapandı İşaretle',
                          style: TextStyle(
                            color: item.isSettled
                                ? Colors.white54
                                : AppColors.primaryLight,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  void _simulateReminder(BuildContext context, String name) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.chat_bubble_outline, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '$name kişisine ödeme hatırlatması simüle edildi (WhatsApp).',
              ),
            ),
          ],
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────
  //  BOŞ DURUM
  // ─────────────────────────────────────────────────────────
  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Icon(
                Icons.account_balance_outlined,
                size: 42,
                color: AppColors.primaryLight,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Borç veya Alacak Kaydı Yok',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Arkadaşlarına verdiğin borçları veya almak\n'
              'istediğin alacakları kaydet ve takip et.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white38,
                fontSize: 13,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.add, size: 20),
              label: const Text(
                'İlk Kaydı Ekle',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
              onPressed: () => _showAddDebtSheet(context),
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────
  //  YENİ KAYIT EKLEME BOTTOM SHEET
  // ─────────────────────────────────────────────────────────
  void _showAddDebtSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const _AddDebtForm(),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  YENİ BORÇ / ALACAK FORMU
// ═══════════════════════════════════════════════════════════
class _AddDebtForm extends ConsumerStatefulWidget {
  const _AddDebtForm();

  @override
  ConsumerState<_AddDebtForm> createState() => _AddDebtFormState();
}

class _AddDebtFormState extends ConsumerState<_AddDebtForm> {
  final _nameCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  /// `false`: Alacağım Var, `true`: Borcum Var
  bool _isDebt = false;
  DateTime? _dueDate;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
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
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Center(
              child: Text(
                'Borç / Alacak Ekle',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 20),

            // ── İşlem Tipi Seçici ─────────────────────────
            Row(
              children: [
                Expanded(
                  child: _typeOption(
                    title: 'Alacağım Var',
                    subtitle: 'Bana ödeyecek',
                    icon: Icons.arrow_downward,
                    color: AppColors.success,
                    selected: !_isDebt,
                    onTap: () => setState(() => _isDebt = false),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _typeOption(
                    title: 'Borcum Var',
                    subtitle: 'Ben ödeyeceğim',
                    icon: Icons.arrow_upward,
                    color: AppColors.expense,
                    selected: _isDebt,
                    onTap: () => setState(() => _isDebt = true),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // ── Kişi Adı ─────────────────────────────────
            const Text(
              'Kişi Adı',
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
            const SizedBox(height: 6),
            _inputField(
              controller: _nameCtrl,
              hint: 'Örn: Ahmet, Mehmet…',
            ),
            const SizedBox(height: 16),

            // ── Tutar ────────────────────────────────────
            const Text(
              'Tutar (₺)',
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
            const SizedBox(height: 6),
            _inputField(
              controller: _amountCtrl,
              hint: '0.00',
              prefixText: '₺ ',
              keyboard: const TextInputType.numberWithOptions(decimal: true),
              isBold: true,
            ),
            const SizedBox(height: 16),

            // ── Hedef Tarih (Opsiyonel) ───────────────────
            const Text(
              'Son Ödeme Tarihi (Opsiyonel)',
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
            const SizedBox(height: 6),
            InkWell(
              onTap: _pickDueDate,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: AppColors.cardDark,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.1),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.calendar_today,
                      color: AppColors.primaryLight,
                      size: 18,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _dueDate == null
                            ? 'Tarih seçmek için tıklayın'
                            : '${_dueDate!.day.toString().padLeft(2, '0')}.'
                                '${_dueDate!.month.toString().padLeft(2, '0')}.'
                                '${_dueDate!.year}',
                        style: TextStyle(
                          color:
                              _dueDate == null ? Colors.white38 : Colors.white,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    if (_dueDate != null)
                      IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () => setState(() => _dueDate = null),
                        visualDensity: VisualDensity.compact,
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // ── Açıklama / Not ────────────────────────────
            const Text(
              'Açıklama / Not (Opsiyonel)',
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
            const SizedBox(height: 6),
            _inputField(
              controller: _noteCtrl,
              hint: 'Örn: Yemek ücreti payı…',
            ),
            const SizedBox(height: 24),

            // ── Kaydet Butonu ────────────────────────────
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _isDebt ? AppColors.expense : AppColors.success,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.check_circle_outline, size: 20),
                label: Text(
                  _isDebt ? 'Borç Kaydet' : 'Alacak Kaydet',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                onPressed: _onSave,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _typeOption({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.18) : AppColors.cardDark,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? color : Colors.white.withValues(alpha: 0.1),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color, size: 16),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: selected ? Colors.white : Colors.white70,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: Colors.white38,
                      fontSize: 10,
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

  Widget _inputField({
    required TextEditingController controller,
    required String hint,
    String? prefixText,
    TextInputType? keyboard,
    bool isBold = false,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboard,
      style: TextStyle(
        color: Colors.white,
        fontSize: isBold ? 22 : 15,
        fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.2)),
        prefixText: prefixText,
        prefixStyle: const TextStyle(
          color: AppColors.primaryLight,
          fontSize: 22,
          fontWeight: FontWeight.bold,
        ),
        filled: true,
        fillColor: AppColors.cardDark,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: Colors.white.withValues(alpha: 0.1),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary),
        ),
      ),
    );
  }

  Future<void> _pickDueDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? now.add(const Duration(days: 7)),
      firstDate: now.subtract(const Duration(days: 30)),
      lastDate: now.add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              surface: AppColors.surfaceDark,
              onSurface: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() => _dueDate = picked);
    }
  }

  void _onSave() {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen kişi adını girin.')),
      );
      return;
    }

    final amount = double.tryParse(_amountCtrl.text.replaceAll(',', '.'));
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen geçerli bir tutar girin.')),
      );
      return;
    }

    final newItem = DebtItem(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      personName: name,
      amount: amount,
      isDebt: _isDebt,
      dueDate: _dueDate,
      note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
    );

    ref.read(debtsProvider.notifier).addDebt(newItem);

    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          _isDebt
              ? '$name kişisine ${CalculationUtils.formatCurrency(amount)} borç eklendi.'
              : '$name kişisinden ${CalculationUtils.formatCurrency(amount)} alacak eklendi.',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }
}
