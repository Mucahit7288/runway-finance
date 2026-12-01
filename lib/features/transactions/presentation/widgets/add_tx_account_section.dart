import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/calculation_utils.dart';
import '../../providers/account_provider.dart';
import 'add_tx_models.dart';

/// Hesap, tarih, fiş ve not girişini içeren kompakt ayar kartı.
class AddTxConfigCard extends StatelessWidget {
  final AddTxAccountItem selectedAccount;
  final VoidCallback onPickAccount;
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
        color: AppColors.surfaceContainerLowest,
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
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.surfaceContainerHigh,
              ),
              child: Icon(
                selectedAccount.icon,
                size: 16,
                color: AppColors.onSurface,
              ),
            ),
            title: 'HESAP',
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
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(width: 2),
                  const Icon(
                    Icons.expand_more,
                    size: 18,
                    color: AppColors.outline,
                  ),
                ],
              ),
            ),
            onTap: onPickAccount,
          ),
          const _RowDivider(),
          Row(
            children: [
              Expanded(
                child: _ConfigRow(
                  leading: const Icon(
                    Icons.calendar_today_outlined,
                    size: 16,
                    color: AppColors.onSurfaceVariant,
                  ),
                  title: 'TARİH',
                  subtitle: _formatDate(date),
                  trailing: const Icon(
                    Icons.edit_calendar_outlined,
                    size: 16,
                    color: AppColors.outline,
                  ),
                  onTap: onPickDate,
                ),
              ),
              Container(
                width: 1,
                height: 32,
                color: AppColors.surfaceContainerLow,
              ),
              Expanded(
                child: _ConfigRow(
                  leading: Icon(
                    hasReceipt ? Icons.task_alt : Icons.receipt_outlined,
                    size: 16,
                    color: hasReceipt
                        ? AppColors.secondary
                        : AppColors.onSurfaceVariant,
                  ),
                  title: 'FİŞ & BELGE',
                  subtitleWidget: Text(
                    hasReceipt
                        ? (receiptFileName ?? '1 Belge Eklendi')
                        : 'Fotoğraf Ekle',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.secondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Icon(
                    hasReceipt ? Icons.check_circle : Icons.add_a_photo_outlined,
                    size: 16,
                    color: AppColors.secondary,
                  ),
                  onTap: onPickReceipt,
                ),
              ),
            ],
          ),
          const _RowDivider(),
          Row(
            children: [
              const Icon(
                Icons.edit_note_outlined,
                size: 18,
                color: AppColors.outline,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: noteCtrl,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.onSurface,
                  ),
                  decoration: const InputDecoration(
                    hintText: 'Not veya market/marka (örn. Migros, Kahve)...',
                    hintStyle: TextStyle(
                      fontSize: 12,
                      color: AppColors.outline,
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 4),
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
                    style: const TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                      color: AppColors.outline,
                    ),
                  ),
                  if (subtitleWidget != null)
                    subtitleWidget!
                  else
                    Text(
                      subtitle ?? '',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.onSurface,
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
      color: AppColors.surfaceContainerLow,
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
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
                      color: AppColors.outlineVariant.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    const Expanded(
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
                              color: AppColors.onSurface,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'İşlemin bakiyesinden düşüleceği hesabı belirleyin',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.close,
                        size: 20,
                        color: AppColors.outline,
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
                      color: AppColors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.outlineVariant.withValues(alpha: 0.5),
                      ),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          size: 18,
                          color: AppColors.onSurfaceVariant,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Cüzdanınızda kayıtlı hesap bulunmuyor. Varsayılan nakit hesabı seçili.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.onSurfaceVariant,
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
                              ? AppColors.surfaceContainerLow
                              : AppColors.surfaceContainerLowest,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.onSurface
                                : AppColors.outlineVariant
                                    .withValues(alpha: 0.5),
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
                                    ? AppColors.onSurface
                                    : AppColors.surfaceContainerHigh,
                              ),
                              child: Icon(
                                acc.icon,
                                size: 18,
                                color: isSelected
                                    ? Colors.white
                                    : AppColors.onSurface,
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
                                      color: AppColors.onSurface,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    acc.shortName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.onSurfaceVariant,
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
                                  style: const TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.onSurface,
                                  ),
                                ),
                                if (isSelected)
                                  const Padding(
                                    padding: EdgeInsets.only(top: 2),
                                    child: Icon(
                                      Icons.check_circle,
                                      size: 16,
                                      color: AppColors.secondary,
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
                      foregroundColor: AppColors.onSurface,
                      side: const BorderSide(color: AppColors.outlineVariant),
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
