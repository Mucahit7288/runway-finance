import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/calculation_utils.dart';
import '../../../core/utils/notification_service.dart';
import '../../../widgets/common_widgets.dart';
import '../../dashboard/providers/capital_provider.dart';
import '../providers/subscriptions_provider.dart';

// ─────────────────────────────────────────────────────────
//  Kategori seçenekleri (Abonelik Ekleme/Düzenleme formu için)
// ─────────────────────────────────────────────────────────
class _SubCategory {
  final String name;
  final String emoji;
  const _SubCategory(this.name, this.emoji);
}

const List<_SubCategory> _subCategories = [
  _SubCategory('Konut', '🏠'),
  _SubCategory('Fatura', '📄'),
  _SubCategory('Eğlence', '🎵'),
  _SubCategory('Sağlık', '🏋️'),
  _SubCategory('Teknoloji', '📱'),
  _SubCategory('Diğer', '📦'),
];

String _emojiForCat(String category) {
  for (final c in _subCategories) {
    if (c.name == category) return c.emoji;
  }
  return '📦';
}

// ═══════════════════════════════════════════════════════════
//  ANA EKRAN
// ═══════════════════════════════════════════════════════════
/// Abonelikler ve sabit giderler yönetim ekranı.
class SubscriptionsScreen extends ConsumerWidget {
  const SubscriptionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(subscriptionsProvider);
    final items = state.items.where((s) => s.isActive).toList()
      ..sort((a, b) => a.paymentDay.compareTo(b.paymentDay));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Abonelikler'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            tooltip: 'Sabit Gider Ekle',
            onPressed: () => _showAddSheet(context),
          ),
        ],
      ),
      body: SafeArea(
        child: items.isEmpty
            ? _buildEmptyState(context)
            : Column(
                children: [
                  // ── Özet paneli ───────────────────────
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                    child: _buildSummaryPanel(context, state),
                  ),
                  const SizedBox(height: 12),

                  // ── Liste Başlığı & Ekle Butonu ───────
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Aboneliklerim & Giderler',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            elevation: 0,
                          ),
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text(
                            'Abonelik Ekle',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          onPressed: () => _showAddSheet(context),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),

                  // ── Abonelik listesi ──────────────────
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      itemCount: items.length,
                      itemBuilder: (context, index) =>
                          _buildSubscriptionCard(context, ref, items[index]),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────
  //  ÖZET PANELİ
  // ─────────────────────────────────────────────────────────
  Widget _buildSummaryPanel(BuildContext context, SubscriptionsState state) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Aylık Toplam Sabit Gider',
                style: TextStyle(color: Colors.white60, fontSize: 13),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${state.activeCount} aktif',
                  style: const TextStyle(
                    color: AppColors.primaryLight,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            CalculationUtils.formatCurrency(state.totalMonthly),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _summaryMini(
                  icon: Icons.check_circle_outline,
                  iconColor: AppColors.success,
                  label: 'Bu Ay Ödenen',
                  value: state.paidThisMonth,
                  valueColor: AppColors.success,
                ),
              ),
              Container(height: 36, width: 1, color: Colors.white10),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: 14),
                  child: _summaryMini(
                    icon: Icons.schedule,
                    iconColor: AppColors.warning,
                    label: 'Kalan Ödeme',
                    value: state.remainingThisMonth,
                    valueColor: AppColors.warning,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryMini({
    required IconData icon,
    required Color iconColor,
    required String label,
    required double value,
    required Color valueColor,
  }) {
    return Row(
      children: [
        Icon(icon, color: iconColor, size: 16),
        const SizedBox(width: 6),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(color: Colors.white38, fontSize: 11),
            ),
            Text(
              CalculationUtils.formatCurrency(value),
              style: TextStyle(
                color: valueColor,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────────────────
  //  ABONELİK KARTI
  // ─────────────────────────────────────────────────────────
  Widget _buildSubscriptionCard(
    BuildContext context,
    WidgetRef ref,
    SubscriptionItem item,
  ) {
    final days = item.daysUntilPayment;
    final isPaid = item.isPaidThisMonth;

    Color statusColor;
    String statusLabel;
    if (isPaid) {
      statusColor = AppColors.success;
      statusLabel = 'Bu Ay Ödendi ✓';
    } else if (days == 0) {
      statusColor = AppColors.danger;
      statusLabel = 'Bugün! ⚠️';
    } else if (days <= 2) {
      statusColor = AppColors.warning;
      statusLabel = 'Yaklaşıyor · $days gün kaldı ⚠️';
    } else {
      statusColor = Colors.white54;
      statusLabel = '$days gün var';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardDark.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isPaid
              ? AppColors.success.withValues(alpha: 0.15)
              : (days <= 2
                  ? statusColor.withValues(alpha: 0.25)
                  : Colors.white.withValues(alpha: 0.08)),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              // Emoji dairesi
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(13),
                ),
                alignment: Alignment.center,
                child: Text(item.emoji, style: const TextStyle(fontSize: 22)),
              ),
              const SizedBox(width: 12),

              // Ad + tutar + gün
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Text(
                          CalculationUtils.formatCurrency(item.amount),
                          style: const TextStyle(
                            color: AppColors.primaryLight,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          "Her ayın ${item.paymentDay}'${_daySuffix(item.paymentDay)}",
                          style: const TextStyle(
                            color: Colors.white38,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Düzenle Butonu
              IconButton(
                icon: const Icon(
                  Icons.edit_outlined,
                  size: 20,
                  color: AppColors.primaryLight,
                ),
                tooltip: 'Aboneliği Düzenle',
                onPressed: () => _showAddSheet(context, itemToEdit: item),
                visualDensity: VisualDensity.compact,
              ),

              // Hatırlatıcı Zili (Gerçek Bildirim Gönderir)
              IconButton(
                icon: Icon(
                  item.reminderEnabled
                      ? Icons.notifications_active
                      : Icons.notifications_off_outlined,
                  size: 20,
                  color: item.reminderEnabled
                      ? AppColors.primary
                      : Colors.white24,
                ),
                tooltip: item.reminderEnabled
                    ? 'Hatırlatıcı Aktif (Bildirim Gönderir)'
                    : 'Hatırlatıcı Kapalı',
                onPressed: () async {
                  final newStatus = !item.reminderEnabled;
                  ref
                      .read(subscriptionsProvider.notifier)
                      .toggleReminder(item.id);

                  if (newStatus) {
                    final intId = int.tryParse(item.id) ?? 1;
                    await NotificationService.scheduleSubscriptionReminder(
                      id: intId,
                      subscriptionName: item.name,
                      amount: item.amount,
                      paymentDay: item.paymentDay,
                    );
                  }

                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        newStatus
                            ? '🔔 ${item.name} için bildirim hatırlatıcısı aktifleşti ve cihazda kuruldu!'
                            : '🔕 ${item.name} hatırlatıcısı kapatıldı.',
                      ),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                },
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Alt satır: Durum rozeti + Ödendi butonu
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  statusLabel,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const Spacer(),
              if (!isPaid)
                _actionChip(
                  label: 'Ödendi İşaretle',
                  icon: Icons.check,
                  color: AppColors.success,
                  onTap: () => _markAsPaid(context, ref, item),
                )
              else
                _actionChip(
                  label: 'Geri Al',
                  icon: Icons.undo,
                  color: Colors.white38,
                  onTap: () {
                    ref
                        .read(subscriptionsProvider.notifier)
                        .togglePaid(item.id);
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _actionChip({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _markAsPaid(
    BuildContext context,
    WidgetRef ref,
    SubscriptionItem item,
  ) {
    ref.read(subscriptionsProvider.notifier).togglePaid(item.id);

    ref.read(capitalProvider.notifier).addManualExpense(
          category: item.category,
          amount: item.amount,
          note: '${item.emoji} ${item.name} – Aylık sabit gider',
        );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${item.emoji} ${item.name} ödendi olarak işaretlendi '
          '(${CalculationUtils.formatCurrency(item.amount)})',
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
                Icons.subscriptions_outlined,
                size: 42,
                color: AppColors.primaryLight,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Henüz sabit gider eklenmedi',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Kira, abonelik (Spotify, Netflix) ve fatura\n'
              'gibi sabit giderlerini ekleyebilirsin.',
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
                'İlk Aboneliğini Ekle',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
              onPressed: () => _showAddSheet(context),
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────
  //  YENİ SABİT GİDER EKLEME / DÜZENLEME BOTTOM SHEET
  // ─────────────────────────────────────────────────────────
  void _showAddSheet(BuildContext context, {SubscriptionItem? itemToEdit}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _AddSubscriptionForm(itemToEdit: itemToEdit),
    );
  }
}

String _daySuffix(int day) {
  if (day == 1 || day == 5 || day == 15 || day == 25) return 'i';
  return 'i';
}

// ═══════════════════════════════════════════════════════════
//  ABONELİK EKLEME / DÜZENLEME FORMU
// ═══════════════════════════════════════════════════════════
class _AddSubscriptionForm extends ConsumerStatefulWidget {
  final SubscriptionItem? itemToEdit;
  const _AddSubscriptionForm({this.itemToEdit});

  @override
  ConsumerState<_AddSubscriptionForm> createState() =>
      _AddSubscriptionFormState();
}

class _AddSubscriptionFormState extends ConsumerState<_AddSubscriptionForm> {
  late TextEditingController _nameCtrl;
  late TextEditingController _amountCtrl;
  late String _selectedCategory;
  late int _paymentDay;
  late bool _reminderEnabled;

  bool get isEditing => widget.itemToEdit != null;

  @override
  void initState() {
    super.initState();
    final item = widget.itemToEdit;
    _nameCtrl = TextEditingController(text: item?.name ?? '');
    _amountCtrl = TextEditingController(
      text: item != null ? item.amount.toStringAsFixed(2) : '',
    );
    _selectedCategory = item?.category ?? 'Fatura';
    _paymentDay = item?.paymentDay ?? 15;
    _reminderEnabled = item?.reminderEnabled ?? true;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _amountCtrl.dispose();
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
            Center(
              child: Text(
                isEditing ? 'Aboneliği Düzenle' : 'Sabit Gider Ekle',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 24),

            // ── Gider Adı ───────────────────────────────
            const Text(
              'Gider Adı',
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
            const SizedBox(height: 6),
            _inputField(
              controller: _nameCtrl,
              hint: 'Örn: Netflix, Kira, Spor…',
            ),
            const SizedBox(height: 18),

            // ── Tutar ───────────────────────────────────
            const Text(
              'Aylık Tutar (₺)',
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
            const SizedBox(height: 18),

            // ── Ödeme Günü (Slider) ─────────────────────
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Ödeme Günü',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    "Her ayın $_paymentDay'i",
                    style: const TextStyle(
                      color: AppColors.primaryLight,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            SliderTheme(
              data: SliderThemeData(
                activeTrackColor: AppColors.primary,
                inactiveTrackColor: Colors.white12,
                thumbColor: AppColors.primaryLight,
                overlayColor: AppColors.primary.withValues(alpha: 0.15),
                valueIndicatorColor: AppColors.primary,
                valueIndicatorTextStyle: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              child: Slider(
                value: _paymentDay.toDouble(),
                min: 1,
                max: 31,
                divisions: 30,
                label: '$_paymentDay',
                onChanged: (v) => setState(() => _paymentDay = v.toInt()),
              ),
            ),
            const SizedBox(height: 14),

            // ── Kategori ────────────────────────────────
            const Text(
              'Kategori',
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _subCategories.map((cat) {
                final selected = _selectedCategory == cat.name;
                return GestureDetector(
                  onTap: () => setState(() => _selectedCategory = cat.name),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.primary.withValues(alpha: 0.25)
                          : AppColors.cardDark,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: selected
                            ? AppColors.primary
                            : Colors.white.withValues(alpha: 0.1),
                        width: selected ? 1.5 : 1,
                      ),
                    ),
                    child: Text(
                      '${cat.emoji} ${cat.name}',
                      style: TextStyle(
                        color: selected
                            ? AppColors.primaryLight
                            : Colors.white70,
                        fontSize: 13,
                        fontWeight:
                            selected ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 18),

            // ── Hatırlatıcı ─────────────────────────────
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.cardDark,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.08),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    _reminderEnabled
                        ? Icons.notifications_active
                        : Icons.notifications_off_outlined,
                    color: _reminderEnabled
                        ? AppColors.primary
                        : Colors.white30,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      '2 gün önce bildirim gönder',
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ),
                  Switch(
                    value: _reminderEnabled,
                    onChanged: (v) => setState(() => _reminderEnabled = v),
                    activeThumbColor: AppColors.primary,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // ── Kaydet / Güncelle & Sil Butonları ───────
            Row(
              children: [
                if (isEditing) ...[
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.expense,
                        side: const BorderSide(color: AppColors.expense),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      icon: const Icon(Icons.delete_outline, size: 18),
                      label: const Text('Sil'),
                      onPressed: _onDelete,
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    icon: const Icon(Icons.check_circle_outline, size: 20),
                    label: Text(
                      isEditing ? 'Güncelle' : 'Kaydet',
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

  Future<void> _onSave() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      _showError('Lütfen gider adını girin.');
      return;
    }
    final amount = double.tryParse(_amountCtrl.text.replaceAll(',', '.'));
    if (amount == null || amount <= 0) {
      _showError('Lütfen geçerli bir tutar girin.');
      return;
    }

    final emoji = _emojiForCat(_selectedCategory);

    if (isEditing) {
      final updated = widget.itemToEdit!.copyWith(
        name: name,
        emoji: emoji,
        category: _selectedCategory,
        amount: amount,
        paymentDay: _paymentDay,
        reminderEnabled: _reminderEnabled,
      );
      await ref
          .read(subscriptionsProvider.notifier)
          .updateSubscription(updated);
    } else {
      final newItem = SubscriptionItem(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        name: name,
        emoji: emoji,
        category: _selectedCategory,
        amount: amount,
        paymentDay: _paymentDay,
        reminderEnabled: _reminderEnabled,
      );
      await ref.read(subscriptionsProvider.notifier).addSubscription(newItem);
    }

    if (_reminderEnabled) {
      final intId = int.tryParse(widget.itemToEdit?.id ?? '') ?? 1;
      await NotificationService.scheduleSubscriptionReminder(
        id: intId,
        subscriptionName: name,
        amount: amount,
        paymentDay: _paymentDay,
      );
    }

    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          isEditing
              ? '$emoji $name güncellendi!'
              : '$emoji $name eklendi (${CalculationUtils.formatCurrency(amount)}/ay)',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _onDelete() async {
    if (widget.itemToEdit != null) {
      await ref
          .read(subscriptionsProvider.notifier)
          .removeSubscription(widget.itemToEdit!.id);

      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context);
      messenger.showSnackBar(
        SnackBar(
          content: Text('${widget.itemToEdit!.name} aboneliği silindi.'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg)),
    );
  }
}
