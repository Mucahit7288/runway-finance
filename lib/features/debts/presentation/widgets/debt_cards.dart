import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/theme_colors.dart';
import '../../../../core/utils/calculation_utils.dart';
import '../../providers/debts_provider.dart';

// ─────────────────────────────────────────────────────────
//  Filtre
// ─────────────────────────────────────────────────────────
enum DebtFilter { all, receivable, payable }

// ── Özet Bölümü ───────────────────────────────────────────
class DebtSummarySection extends StatelessWidget {
  final DebtsState state;

  const DebtSummarySection({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final net = state.netBalance;
    final isPositive = net >= 0;

    return Column(
      children: [
        // Net denge kartı
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: context.cardColor,
            borderRadius: BorderRadius.circular(16),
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
                  Expanded(
                    child: Text(
                      'NET DENGE',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                        color: context.textMuted,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isPositive
                          ? (context.isDark
                              ? context.accentGreen.withValues(alpha: 0.16)
                              : AppColors.secondaryContainer.withValues(
                                  alpha: 0.35,
                                ))
                          : (context.isDark
                              ? context.accentRed.withValues(alpha: 0.16)
                              : AppColors.errorContainer.withValues(
                                  alpha: 0.4,
                                )),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      isPositive ? 'Alacaklısın' : 'Borçlusun',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: isPositive
                            ? context.accentGreen
                            : context.accentRed,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                (isPositive ? '+' : '') + CalculationUtils.formatCurrency(net),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                  color: isPositive ? context.accentGreen : context.accentRed,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Alacaklar eksi Borçlar',
                style: TextStyle(
                  fontSize: 12,
                  color: context.textMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Alt iki kart
        Row(
          children: [
            Expanded(
              child: _MiniSummaryCard(
                label: 'Alacaklar',
                amount: state.totalReceivable,
                icon: Icons.arrow_downward_outlined,
                color: context.accentGreen,
                bgColor: context.isDark
                    ? context.accentGreen.withValues(alpha: 0.16)
                    : AppColors.secondaryContainer.withValues(alpha: 0.25),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MiniSummaryCard(
                label: 'Borçlar',
                amount: state.totalPayable,
                icon: Icons.arrow_upward_outlined,
                color: context.accentRed,
                bgColor: context.isDark
                    ? context.accentRed.withValues(alpha: 0.16)
                    : AppColors.errorContainer.withValues(alpha: 0.35),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _MiniSummaryCard extends StatelessWidget {
  final String label;
  final double amount;
  final IconData icon;
  final Color color;
  final Color bgColor;

  const _MiniSummaryCard({
    required this.label,
    required this.amount,
    required this.icon,
    required this.color,
    required this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: context.textMuted,
                  ),
                ),
                Text(
                  CalculationUtils.formatCurrency(amount),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: color,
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

// ── Filtre Bar ────────────────────────────────────────────
class DebtFilterBar extends StatelessWidget {
  final DebtFilter current;
  final ValueChanged<DebtFilter> onChanged;

  const DebtFilterBar({
    super.key,
    required this.current,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final filters = [
      (DebtFilter.all, 'Tümü'),
      (DebtFilter.receivable, 'Alacaklar'),
      (DebtFilter.payable, 'Borçlar'),
    ];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: context.surfaceLowColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: filters.map((entry) {
          final isActive = current == entry.$1;
          return Expanded(
            child: GestureDetector(
              onTap: () => onChanged(entry.$1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: isActive ? context.primaryButtonBg : Colors.transparent,
                  borderRadius: BorderRadius.circular(9),
                ),
                alignment: Alignment.center,
                child: Text(
                  entry.$2,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isActive
                        ? context.primaryButtonFg
                        : context.textMuted,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ── Borç/Alacak Kartı ────────────────────────────────────
class DebtCard extends StatelessWidget {
  final DebtItem item;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  const DebtCard({
    super.key,
    required this.item,
    required this.onToggle,
    required this.onDelete,
  });

  String get _initials {
    final parts = item.personName.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    }
    return parts.first.isNotEmpty ? parts.first[0].toUpperCase() : '?';
  }

  String get _dueDateText {
    if (item.dueDate == null) return '';
    final d = item.dueDate!;
    return '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final isDebt = item.isDebt;
    final color = isDebt ? context.accentRed : context.accentGreen;
    final bgColor = isDebt
        ? (context.isDark
            ? context.accentRed.withValues(alpha: 0.16)
            : AppColors.errorContainer.withValues(alpha: 0.4))
        : (context.isDark
            ? context.accentGreen.withValues(alpha: 0.16)
            : AppColors.secondaryContainer.withValues(alpha: 0.3));
    final days = item.daysUntilDue;
    final isUrgent = !item.isSettled && days != null && days <= 7;

    return Material(
      color: context.cardColor,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: () => _showDetailSheet(context),
        onLongPress: () {
          HapticFeedback.mediumImpact();
          _showActionsSheet(context);
        },
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              // Avatar
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),
                alignment: Alignment.center,
                child: Text(
                  _initials,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ),
              const SizedBox(width: 12),

              // Orta bilgi
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            item.personName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: item.isSettled
                                  ? context.textMuted
                                  : context.textPrimary,
                              decoration: item.isSettled
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    if (item.note != null && item.note!.isNotEmpty)
                      Text(
                        item.note!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: context.textMuted,
                        ),
                      ),
                    if (_dueDateText.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          'Vade: $_dueDateText',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: context.textMuted,
                          ),
                        ),
                      ),
                    // Chip satırı
                    if (item.isSettled || isUrgent)
                      Padding(
                        padding: const EdgeInsets.only(top: 5),
                        child: Row(
                          children: [
                            if (item.isSettled)
                              Flexible(
                                child: _Chip(
                                  label: 'Kapatıldı',
                                  color: context.accentGreen,
                                  bg: context.isDark
                                      ? context.accentGreen.withValues(
                                          alpha: 0.16,
                                        )
                                      : AppColors.secondaryContainer.withValues(
                                          alpha: 0.3,
                                        ),
                                ),
                              ),
                            if (isUrgent)
                              Flexible(
                                child: _Chip(
                                  label:
                                      days == 0 ? 'Bugün!' : '$days gün kaldı',
                                  color: context.isDark
                                      ? AppColors.warning
                                      : AppColors.onWarningContainer,
                                  bg: AppColors.warning.withValues(
                                    alpha: context.isDark ? 0.18 : 0.14,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),

              // Tutar & tip
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    (isDebt ? '-' : '+') +
                        CalculationUtils.formatCurrency(item.amount),
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: item.isSettled ? context.textMuted : color,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: bgColor,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      isDebt ? 'Borç' : 'Alacak',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: color,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showDetailSheet(BuildContext context) {
    final accent = item.isDebt ? context.accentRed : context.accentGreen;
    final avatarBg = item.isDebt
        ? (context.isDark
            ? context.accentRed.withValues(alpha: 0.16)
            : AppColors.errorContainer.withValues(alpha: 0.4))
        : (context.isDark
            ? context.accentGreen.withValues(alpha: 0.16)
            : AppColors.secondaryContainer.withValues(alpha: 0.3));

    showModalBottomSheet(
      context: context,
      backgroundColor: context.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: context.borderSubtle,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: avatarBg,
              ),
              alignment: Alignment.center,
              child: Text(
                _initials,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: accent,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              item.personName,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: context.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              (item.isDebt ? '-' : '+') +
                  CalculationUtils.formatCurrency(item.amount),
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 28,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
                color: accent,
              ),
            ),
            const SizedBox(height: 16),
            if (item.note != null && item.note!.isNotEmpty) ...[
              _DetailRow(icon: Icons.notes, label: 'Not', value: item.note!),
              const SizedBox(height: 8),
            ],
            if (item.dueDate != null) ...[
              _DetailRow(
                icon: Icons.calendar_today,
                label: 'Vade Tarihi',
                value: _dueDateText,
              ),
              const SizedBox(height: 8),
            ],
            _DetailRow(
              icon: item.isSettled ? Icons.check_circle : Icons.pending,
              label: 'Durum',
              value: item.isSettled ? 'Kapatıldı' : 'Açık',
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  onToggle();
                },
                style: FilledButton.styleFrom(
                  backgroundColor: item.isSettled
                      ? context.surfaceMidColor
                      : context.primaryButtonBg,
                  foregroundColor: item.isSettled
                      ? context.textPrimary
                      : context.primaryButtonFg,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: Icon(
                  item.isSettled ? Icons.undo : Icons.check_circle_outline,
                  size: 18,
                ),
                label: Text(
                  item.isSettled
                      ? 'Yeniden Aç'
                      : (item.isDebt ? 'Ödendi Olarak İşaretle' : 'Tahsil Edildi'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showActionsSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: context.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: context.borderSubtle,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              item.personName,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: context.textPrimary,
              ),
            ),
            const SizedBox(height: 16),
            _ActionTile(
              icon: item.isSettled ? Icons.undo : Icons.check_circle_outline,
              label: item.isSettled
                  ? 'Yeniden Aç'
                  : (item.isDebt ? 'Ödendi Olarak İşaretle' : 'Tahsil Edildi'),
              color: context.accentGreen,
              onTap: () {
                Navigator.pop(context);
                onToggle();
              },
            ),
            _ActionTile(
              icon: Icons.delete_outline,
              label: 'Kaydı Sil',
              color: context.accentRed,
              onTap: () {
                Navigator.pop(context);
                onDelete();
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final Color color;
  final Color bg;

  const _Chip({required this.label, required this.color, required this.bg});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.surfaceLowColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: context.textMuted),
          const SizedBox(width: 10),
          Text(
            '$label: ',
            style: TextStyle(
              fontSize: 13,
              color: context.textMuted,
            ),
          ),
          Expanded(
            child: Text(
              value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: context.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
          child: Row(
            children: [
              Icon(icon, size: 22, color: color),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Boş Durum ─────────────────────────────────────────────
class DebtEmptyState extends StatelessWidget {
  final DebtFilter filter;

  const DebtEmptyState({super.key, required this.filter});

  @override
  Widget build(BuildContext context) {
    final label = filter == DebtFilter.receivable
        ? 'alacak kaydı'
        : filter == DebtFilter.payable
            ? 'borç kaydı'
            : 'kayıt';
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Column(
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: context.surfaceLowColor,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.handshake_outlined,
                size: 36,
                color: context.borderSubtle,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Henüz $label yok',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: context.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Sağ üstteki + Ekle butonuyla\nyeni bir kayıt oluşturabilirsiniz.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: context.textMuted,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Yeni Kayıt Formu ──────────────────────────────────────
class AddDebtSheet extends StatefulWidget {
  final ValueChanged<DebtItem> onAdd;

  const AddDebtSheet({super.key, required this.onAdd});

  @override
  State<AddDebtSheet> createState() => _AddDebtSheetState();
}

class _AddDebtSheetState extends State<AddDebtSheet> {
  bool _isDebt = false; // false = Alacak, true = Borç
  final _nameCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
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
        left: 24,
        right: 24,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: context.borderSubtle,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Yeni Kayıt',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: context.textPrimary,
            ),
          ),
          const SizedBox(height: 16),

          // Alacak / Borç toggle
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: context.surfaceLowColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                _TypeBtn(
                  label: 'Alacak',
                  icon: Icons.arrow_downward,
                  isActive: !_isDebt,
                  color: context.accentGreen,
                  onTap: () => setState(() => _isDebt = false),
                ),
                _TypeBtn(
                  label: 'Borç',
                  icon: Icons.arrow_upward,
                  isActive: _isDebt,
                  color: context.accentRed,
                  onTap: () => setState(() => _isDebt = true),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // İsim
          _SheetField(
            controller: _nameCtrl,
            label: 'Kişi Adı',
            hint: 'Ahmet Yılmaz',
            icon: Icons.person_outline,
          ),
          const SizedBox(height: 10),

          // Tutar
          _SheetField(
            controller: _amountCtrl,
            label: 'Tutar (₺)',
            hint: '0,00',
            icon: Icons.payments_outlined,
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 10),

          // Vade tarihi
          Material(
            color: context.surfaceLowColor,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: DateTime.now().add(const Duration(days: 30)),
                  firstDate: DateTime.now(),
                  lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
                );
                if (picked != null) setState(() => _dueDate = picked);
              },
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.calendar_today_outlined,
                      size: 20,
                      color: context.textMuted,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _dueDate == null
                            ? 'Vade Tarihi (isteğe bağlı)'
                            : '${_dueDate!.day.toString().padLeft(2, '0')}.${_dueDate!.month.toString().padLeft(2, '0')}.${_dueDate!.year}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          color: _dueDate == null
                              ? context.textMuted
                              : context.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Not
          _SheetField(
            controller: _noteCtrl,
            label: 'Not (isteğe bağlı)',
            hint: 'Kira ödemesi, vb.',
            icon: Icons.notes_outlined,
          ),
          const SizedBox(height: 20),

          // Kaydet
          SizedBox(
            width: double.infinity,
            child: Material(
              color: context.primaryButtonBg,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                onTap: _save,
                borderRadius: BorderRadius.circular(14),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Center(
                    child: Text(
                      'Kaydet',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: context.primaryButtonFg,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _save() {
    final name = _nameCtrl.text.trim();
    final amountStr =
        _amountCtrl.text.replaceAll(',', '.').replaceAll('₺', '').trim();
    final amount = double.tryParse(amountStr) ?? 0.0;
    if (name.isEmpty || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen ad ve tutar giriniz.')),
      );
      return;
    }
    widget.onAdd(
      DebtItem(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        personName: name,
        amount: amount,
        isDebt: _isDebt,
        dueDate: _dueDate,
        note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
      ),
    );
    Navigator.of(context).pop();
  }
}

class _TypeBtn extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isActive;
  final Color color;
  final VoidCallback onTap;

  const _TypeBtn({
    required this.label,
    required this.icon,
    required this.isActive,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isActive ? context.primaryButtonBg : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: isActive ? context.primaryButtonFg : context.textMuted,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: isActive
                        ? context.primaryButtonFg
                        : context.textMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SheetField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final TextInputType keyboardType;

  const _SheetField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    this.keyboardType = TextInputType.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.surfaceLowColor,
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 20, color: context.textMuted),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              keyboardType: keyboardType,
              style: TextStyle(fontSize: 14, color: context.textPrimary),
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: hint,
                hintStyle: TextStyle(color: context.borderSubtle),
                labelText: label,
                labelStyle: TextStyle(
                  fontSize: 12,
                  color: context.textMuted,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
