import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/theme_colors.dart';
import '../../../../core/utils/calculation_utils.dart';
import '../../providers/account_provider.dart';
import 'add_tx_models.dart';

/// Hesap, tarih, fiş ve not girişini içeren kompakt ayar kartı.
class AddTxConfigCard extends StatelessWidget {
  final AddTxAccountItem selectedAccount;
  final VoidCallback onPickAccount;
  final bool isTransfer;
  final AddTxAccountItem? targetAccount;
  final VoidCallback? onPickTargetAccount;
  final DateTime date;
  final VoidCallback onPickDate;
  final bool hasReceipt;
  final String? receiptFileName;
  final VoidCallback onPickReceipt;
  final TextEditingController noteCtrl;

  const AddTxConfigCard({
    super.key,
    required this.selectedAccount,
    required this.onPickAccount,
    this.isTransfer = false,
    this.targetAccount,
    this.onPickTargetAccount,
    required this.date,
    required this.onPickDate,
    required this.hasReceipt,
    required this.receiptFileName,
    required this.onPickReceipt,
    required this.noteCtrl,
  });

  String _formatDate(DateTime d) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(d.year, d.month, d.day);
    if (target == today) {
      return 'Bugün, ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    }
    return '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          _ConfigRow(
            leading: Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Theme.of(context).colorScheme.surfaceContainerHigh,
              ),
              child: Icon(
                selectedAccount.icon,
                size: 16,
                color: context.textPrimary,
              ),
            ),
            title: isTransfer ? 'KAYNAK HESAP' : 'HESAP',
            subtitle: selectedAccount.shortName,
            trailing: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 130),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      selectedAccount.balance,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: context.textMuted,
                      ),
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(
                    Icons.expand_more,
                    size: 18,
                    color: context.textMuted,
                  ),
                ],
              ),
            ),
            onTap: onPickAccount,
          ),
          if (isTransfer) ...[
            const _RowDivider(),
            _ConfigRow(
              leading: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Theme.of(context).colorScheme.surfaceContainerHigh,
                ),
                child: Icon(
                  targetAccount?.icon ?? Icons.swap_horiz_rounded,
                  size: 16,
                  color: context.accentGreen,
                ),
              ),
              title: 'HEDEF HESAP',
              subtitle: targetAccount?.shortName ?? 'Hedef hesap seçin',
              trailing: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 130),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (targetAccount != null)
                      Flexible(
                        child: Text(
                          targetAccount!.balance,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: context.textMuted,
                          ),
                        ),
                      ),
                    const SizedBox(width: 2),
                    Icon(
                      Icons.expand_more,
                      size: 18,
                      color: context.textMuted,
                    ),
                  ],
                ),
              ),
              onTap: onPickTargetAccount ?? onPickAccount,
            ),
          ],
          const _RowDivider(),
          Row(
            children: [
              Expanded(
                child: _ConfigRow(
                  leading: Icon(
                    Icons.calendar_today_outlined,
                    size: 16,
                    color: context.textMuted,
                  ),
                  title: 'TARİH',
                  subtitle: _formatDate(date),
                  trailing: Icon(
                    Icons.edit_calendar_outlined,
                    size: 16,
                    color: context.textMuted,
                  ),
                  onTap: onPickDate,
                ),
              ),
              Container(
                width: 1,
                height: 32,
                color: context.surfaceLowColor,
              ),
              Expanded(
                child: _ConfigRow(
                  leading: Icon(
                    hasReceipt ? Icons.task_alt : Icons.receipt_outlined,
                    size: 16,
                    color: hasReceipt
                        ? context.accentGreen
                        : context.textMuted,
                  ),
                  title: 'FİŞ & BELGE',
                  subtitleWidget: Text(
                    hasReceipt
                        ? (receiptFileName ?? '1 Belge Eklendi')
                        : 'Fotoğraf Ekle',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: context.accentGreen,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Icon(
                    hasReceipt ? Icons.check_circle : Icons.add_a_photo_outlined,
                    size: 16,
                    color: context.accentGreen,
                  ),
                  onTap: onPickReceipt,
                ),
              ),
            ],
          ),
          const _RowDivider(),
          Row(
            children: [
              Icon(
                Icons.edit_note_outlined,
                size: 18,
                color: context.textMuted,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: noteCtrl,
                  style: TextStyle(
                    fontSize: 13,
                    color: context.textPrimary,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Not veya market/marka (örn. Migros, Kahve)...',
                    hintStyle: TextStyle(
                      fontSize: 12,
                      color: context.textMuted,
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 4),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ConfigRow extends StatelessWidget {
  final Widget leading;
  final String title;
  final String? subtitle;
  final Widget? subtitleWidget;
  final Widget? trailing;
  final VoidCallback onTap;

  const _ConfigRow({
    required this.leading,
    required this.title,
    this.subtitle,
    this.subtitleWidget,
    this.trailing,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Row(
          children: [
            leading,
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                      color: context.textMuted,
                    ),
                  ),
                  if (subtitleWidget != null)
                    subtitleWidget!
                  else
                    Text(
                      subtitle ?? '',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: context.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 4),
              trailing!,
            ],
          ],
        ),
      ),
    );
  }
}

class _RowDivider extends StatelessWidget {
  const _RowDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1,
      margin: const EdgeInsets.symmetric(vertical: 2),
      color: context.surfaceLowColor,
    );
  }
}

/// Ödeme hesabı seçimi için alt sayfayı açar.
void showAddTxAccountPickerSheet({
  required BuildContext context,
  required List<AccountItem> realAccounts,
  required AddTxAccountItem selectedAccount,
  required ValueChanged<AddTxAccountItem> onAccountSelected,
}) {
  HapticFeedback.selectionClick();
  final availableAccounts = realAccounts.isNotEmpty
      ? realAccounts
          .map(
            (acc) => AddTxAccountItem(
              id: acc.id.toString(),
              name: acc.name,
              shortName: acc.name,
              balance: CalculationUtils.formatCurrency(acc.balance),
              icon: acc.icon,
            ),
          )
          .toList()
      : [kDefaultAddTxAccount];

  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) {
      return Container(
        decoration: BoxDecoration(
          color: ctx.cardColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: ctx.borderSubtle.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Ödeme Hesabı Seçin',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: ctx.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'İşlemin bakiyesinden düşüleceği hesabı belirleyin',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: ctx.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        Icons.close,
                        size: 20,
                        color: ctx.textMuted,
                      ),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (realAccounts.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: ctx.surfaceLowColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: ctx.borderSubtle.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          size: 18,
                          color: ctx.textMuted,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Cüzdanınızda kayıtlı hesap bulunmuyor. Varsayılan nakit hesabı seçili.',
                            style: TextStyle(
                              fontSize: 12,
                              color: ctx.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ...availableAccounts.map((acc) {
                  final isSelected = acc.id == selectedAccount.id;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: InkWell(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        onAccountSelected(acc);
                        Navigator.pop(ctx);
                      },
                      borderRadius: BorderRadius.circular(14),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? ctx.surfaceLowColor
                              : ctx.cardColor,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isSelected
                                ? ctx.textPrimary
                                : ctx.borderSubtle.withValues(alpha: 0.5),
                            width: isSelected ? 1.5 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isSelected
                                    ? ctx.primaryButtonBg
                                    : Theme.of(ctx)
                                        .colorScheme
                                        .surfaceContainerHigh,
                              ),
                              child: Icon(
                                acc.icon,
                                size: 18,
                                color: isSelected
                                    ? ctx.primaryButtonFg
                                    : ctx.textPrimary,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    acc.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 14,
                                      fontWeight: isSelected
                                          ? FontWeight.w700
                                          : FontWeight.w600,
                                      color: ctx.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    acc.shortName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: ctx.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  acc.balance,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: ctx.textPrimary,
                                  ),
                                ),
                                if (isSelected)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 2),
                                    child: Icon(
                                      Icons.check_circle,
                                      size: 16,
                                      color: ctx.accentGreen,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Yeni hesap veya kart bağlama akışı Cüzdan modülünde yer almaktadır.',
                          ),
                          duration: Duration(seconds: 2),
                        ),
                      );
                    },
                    icon: const Icon(Icons.add_circle_outline, size: 18),
                    label: const Text(
                      'Yeni Hesap veya Kart Bağla',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: ctx.textPrimary,
                      side: BorderSide(color: ctx.borderSubtle),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
