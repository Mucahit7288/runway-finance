import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/app_colors.dart';
import '../core/utils/calculation_utils.dart';
import '../features/dashboard/providers/capital_provider.dart';
import '../features/transactions/presentation/add_transaction_screen.dart';
import '../features/transactions/providers/account_provider.dart';
import '../services/sms_expense_detector.dart';

/// SMS ile algılanan harcamayı onaylama ve simüle etme modalleri
class SmsExpensePromptDialog {
  SmsExpensePromptDialog._();

  static Future<void> show(
    BuildContext context,
    WidgetRef ref,
    ParsedSmsExpense expense, {
    VoidCallback? onProcessed,
  }) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        decoration: const BoxDecoration(
          color: AppColors.surfaceContainerLowest,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
                  color: AppColors.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.secondary.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.sms_outlined,
                    color: AppColors.secondary,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '💬 SMS ile Gider Algılandı!',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.onSurface,
                        ),
                      ),
                      Text(
                        'Bu harcamayı deftere işlemek ister misiniz?',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.outlineVariant.withValues(alpha: 0.3),
                ),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        expense.bankName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerHigh,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          expense.category,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          expense.merchant,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        CalculationUtils.formatCurrency(expense.amount),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.error,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '"${expense.rawText}"',
                    style: const TextStyle(
                      fontSize: 11,
                      fontStyle: FontStyle.italic,
                      color: AppColors.onSurfaceVariant,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () async {
                      await SmsExpenseDetector.instance
                          .markSmsAsProcessed(expense.rawText);
                      if (ctx.mounted) Navigator.pop(ctx);
                      onProcessed?.call();
                    },
                    child: const Text('Yoksay'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () async {
                      await SmsExpenseDetector.instance
                          .markSmsAsProcessed(expense.rawText);
                      if (ctx.mounted) Navigator.pop(ctx);
                      onProcessed?.call();
                      if (context.mounted) {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => AddTransactionScreen(
                              initialAmount: expense.amount,
                              initialCategory: expense.category,
                              initialNote: expense.note,
                              initialBankOrAccountName: expense.bankName,
                            ),
                            fullscreenDialog: true,
                          ),
                        );
                      }
                    },
                    child: const Text('Düzenle'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.secondary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () async {
                      await SmsExpenseDetector.instance
                          .markSmsAsProcessed(expense.rawText);

                      // Eşleşen banka hesabını bul
                      final accounts = ref.read(accountsProvider);
                      final matchedAccount =
                          accounts.cast<AccountItem?>().firstWhere(
                                (a) =>
                                    a != null &&
                                    a.name.toLowerCase().contains(
                                          expense.bankName.toLowerCase(),
                                        ),
                                orElse: () =>
                                    accounts.isNotEmpty ? accounts.first : null,
                              );

                      if (matchedAccount != null) {
                        await ref
                            .read(accountsProvider.notifier)
                            .deductFromAccount(
                              matchedAccount.id,
                              expense.amount,
                            );
                      }

                      await ref.read(capitalProvider.notifier).addManualExpense(
                            category: expense.category,
                            amount: expense.amount,
                            note:
                                '${expense.note}${matchedAccount != null ? " (${matchedAccount.name})" : ""}',
                          );

                      if (ctx.mounted) Navigator.pop(ctx);
                      onProcessed?.call();

                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              '${expense.merchant} harcaması (${CalculationUtils.formatCurrency(expense.amount)}) deftere işlendi!',
                            ),
                            backgroundColor: AppColors.secondary,
                          ),
                        );
                      }
                    },
                    child: const Text(
                      'Evet, Hemen İşle',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// SMS Test & Simülasyon Dialogu
  static Future<void> showSimulationDialog(
    BuildContext context, [
    WidgetRef? ref,
  ]) async {
    final textCtrl = TextEditingController(
      text:
          'Akbank kartınız ile MİGROS TİCARET A.Ş. işyerinden 645,50 TL harcama yapılmıştır.',
    );

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerLowest,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.sms_outlined, color: AppColors.primary),
            SizedBox(width: 8),
            Text(
              'SMS Harcama Simülasyonu',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Gerçek bir banka SMS metni yapıştırın veya örnek metni kullanarak algılama sistemini test edin:',
              style: TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: textCtrl,
              maxLines: 3,
              decoration: InputDecoration(
                filled: true,
                fillColor: AppColors.surfaceContainerLow,
                hintText: 'Banka SMS metnini buraya yapıştırın...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('İptal'),
          ),
          Consumer(
            builder: (actionCtx, consumerRef, _) {
              return ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                ),
                onPressed: () async {
                  final text = textCtrl.text.trim();
                  if (text.isEmpty) return;
                  Navigator.pop(ctx);

                  final expense =
                      await SmsExpenseDetector.instance.parseBankSms(text);
                  if (expense != null && context.mounted) {
                    show(context, ref ?? consumerRef, expense);
                  } else if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Metinden harcama bilgisi çıkarılamadı.'),
                      ),
                    );
                  }
                },
                child: const Text('Simüle Et & Analiz Et'),
              );
            },
          ),
        ],
      ),
    );
  }
}
