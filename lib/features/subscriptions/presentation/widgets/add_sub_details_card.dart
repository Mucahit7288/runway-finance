import 'package:flutter/material.dart';

import '../../../../core/theme/theme_colors.dart';
import '../../../../core/utils/calculation_utils.dart';

// ── 3. Detay Formu Kartı ──────────────────────────────────────────────────────

class AddSubDetailsCard extends StatelessWidget {
  final TextEditingController nameCtrl;
  final FocusNode nameFocus;
  final String categoryLabel;
  final DateTime paymentDate;
  final String daysUntilLabel;
  final String Function(DateTime) formatDate;
  final VoidCallback onPickDate;
  final String? selectedAccountName;
  final double? selectedAccountBalance;
  final bool hasAccounts;
  final VoidCallback onPickAccount;

  const AddSubDetailsCard({
    super.key,
    required this.nameCtrl,
    required this.nameFocus,
    required this.categoryLabel,
    required this.paymentDate,
    required this.daysUntilLabel,
    required this.formatDate,
    required this.onPickDate,
    this.selectedAccountName,
    this.selectedAccountBalance,
    required this.hasAccounts,
    required this.onPickAccount,
  });

  @override
  Widget build(BuildContext context) {
    final outlineColor = Theme.of(context).colorScheme.outline;
    final highSurface = Theme.of(context).colorScheme.surfaceContainerHigh;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.cardColor,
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
          // Servis Adı
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'SERVİS / ABONELİK ADI',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                    color: context.textMuted,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: highSurface,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.label_outline,
                          size: 12, color: context.accentGreen),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          categoryLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: context.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: context.surfaceLowColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: nameCtrl,
                    focusNode: nameFocus,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: context.textPrimary,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Örn: Spotify Aile Planı',
                      hintStyle: TextStyle(
                        fontSize: 15,
                        color: outlineColor,
                      ),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () => nameCtrl.clear(),
                  child: Icon(
                    Icons.cancel_outlined,
                    size: 18,
                    color: outlineColor,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Ödeme Tarihi
          _FormRow(
            icon: Icons.calendar_today_outlined,
            label: 'İLK / SIRADAKİ ÖDEME',
            value: formatDate(paymentDate),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: highSurface,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    daysUntilLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: context.textMuted,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.chevron_right, size: 18, color: outlineColor),
              ],
            ),
            onTap: onPickDate,
          ),
          const SizedBox(height: 8),

          // Ödeme Hesabı (Dinamik ve Aktif)
          _FormRow(
            icon: Icons.account_balance_wallet_outlined,
            label: 'ÖDEME YAPILACAK HESAP',
            value: selectedAccountName ??
                (hasAccounts ? 'Hesap Seçin' : 'Hesap Bulunmuyor'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (selectedAccountBalance != null)
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 96),
                    child: Text(
                      CalculationUtils.formatCurrency(selectedAccountBalance!),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: context.textMuted,
                      ),
                    ),
                  )
                else if (!hasAccounts)
                  Text(
                    'Hesap Ekle',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: context.accentGreen,
                    ),
                  ),
                const SizedBox(width: 4),
                Icon(Icons.expand_more, size: 18, color: outlineColor),
              ],
            ),
            onTap: onPickAccount,
          ),
        ],
      ),
    );
  }
}

class _FormRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Widget trailing;
  final VoidCallback onTap;

  const _FormRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.trailing,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.surfaceLowColor,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              // İkon
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: context.cardColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 20, color: context.textPrimary),
              ),
              const SizedBox(width: 12),

              // Label + Value
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.4,
                        color: context.textMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: context.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),

              trailing,
            ],
          ),
        ),
      ),
    );
  }
}
