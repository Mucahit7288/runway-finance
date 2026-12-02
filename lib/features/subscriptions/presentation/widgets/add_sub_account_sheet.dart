import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/theme_colors.dart';
import '../../../../core/utils/calculation_utils.dart';
import '../../../transactions/providers/account_provider.dart';

// ── Hesap Seçici Bottom Sheet ───────────────────────────────────────────────

void showAddSubAccountPickerSheet({
  required BuildContext context,
  required List<AccountItem> accounts,
  required int? selectedAccountId,
  required ValueChanged<AccountItem> onSelected,
}) {
  HapticFeedback.selectionClick();
  if (accounts.isEmpty) {
    showModalBottomSheet(
      context: context,
      backgroundColor: context.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Theme.of(ctx).colorScheme.surfaceContainerHigh,
              ),
              child: Icon(
                Icons.account_balance_wallet_outlined,
                size: 24,
                color: ctx.textMuted,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Henüz Hesap Eklenmedi',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: ctx.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Abonelik ödemelerinizi takip edebilmek ve bakiyeden otomatik düşebilmek için lütfen önce Cüzdan sekmesinden bir hesap ekleyin.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: ctx.textMuted,
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: ctx.primaryButtonBg,
                  foregroundColor: ctx.primaryButtonFg,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Anladım'),
              ),
            ),
          ],
        ),
      ),
    );
    return;
  }

  showModalBottomSheet(
    context: context,
    backgroundColor: context.cardColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Ödeme Yapılacak Hesabı Seçin',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: ctx.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, size: 20, color: ctx.textPrimary),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: ctx.borderSubtle),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: accounts.length,
                separatorBuilder: (_, _) => Divider(
                  height: 1,
                  indent: 64,
                  color: ctx.borderSubtle,
                ),
                itemBuilder: (_, i) {
                  final acc = accounts[i];
                  final isSelected = acc.id == selectedAccountId;
                  return ListTile(
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isSelected
                            ? (ctx.isDark
                                ? ctx.accentGreen.withValues(alpha: 0.2)
                                : AppColors.secondaryFixed)
                            : Theme.of(ctx).colorScheme.surfaceContainerHigh,
                      ),
                      child: Icon(acc.icon, size: 20, color: ctx.textPrimary),
                    ),
                    title: Text(
                      acc.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight:
                            isSelected ? FontWeight.w600 : FontWeight.w500,
                        color: ctx.textPrimary,
                      ),
                    ),
                    subtitle: Text(
                      acc.type,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: ctx.textMuted,
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 100),
                          child: Text(
                            CalculationUtils.formatCurrency(acc.balance),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: isSelected
                                  ? ctx.accentGreen
                                  : ctx.textPrimary,
                            ),
                          ),
                        ),
                        if (isSelected) ...[
                          const SizedBox(width: 8),
                          Icon(
                            Icons.check_circle,
                            size: 18,
                            color: ctx.accentGreen,
                          ),
                        ],
                      ],
                    ),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      onSelected(acc);
                      Navigator.pop(ctx);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
