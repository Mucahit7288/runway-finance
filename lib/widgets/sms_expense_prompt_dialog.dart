import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/app_colors.dart';
import '../core/utils/calculation_utils.dart';
import '../features/auth/providers/auth_provider.dart';
import '../features/dashboard/providers/capital_provider.dart';
import '../features/transactions/presentation/add_transaction_screen.dart';
import '../features/transactions/providers/account_provider.dart';
import '../services/sms_expense_detector.dart';

/// SMS ile algılanan harcamayı onaylama ve simüle etme modalleri
class SmsExpensePromptDialog {
  SmsExpensePromptDialog._();

  static Future<void> show(
    BuildContext context,
    WidgetRef? ref,
    ParsedSmsExpense expense, {
    VoidCallback? onProcessed,
    bool isSimulation = false,
    bool alreadyProcessedToday = false,
  }) async {
    final pageMessenger = ScaffoldMessenger.maybeOf(context);
    final pageNavigator = Navigator.maybeOf(context);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        var isSubmitting = false;
        return StatefulBuilder(
          builder: (stfCtx, setSheetState) {
            return Consumer(
              builder: (consumerCtx, sheetRef, _) {
                return PopScope(
                  canPop: !isSubmitting,
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onVerticalDragUpdate: isSubmitting ? (_) {} : null,
                    child: Container(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                  decoration: const BoxDecoration(
                    color: AppColors.surfaceContainerLowest,
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(24)),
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
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Flexible(
                                      child: Text(
                                        '💬 SMS ile Gider Algılandı!',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.onSurface,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    if (isSimulation) ...[
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.primary
                                              .withValues(alpha: 0.12),
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: const Text(
                                          'Simülasyon',
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                const Text(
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
                      if (alreadyProcessedToday && !isSimulation) ...[
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'ℹ️ Bu SMS bugün daha önce işlenmiş görünüyor; dilerseniz yeniden kaydedebilirsiniz.',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.primary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppColors.outlineVariant
                                .withValues(alpha: 0.3),
                          ),
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(
                                  child: Text(
                                    expense.bankName,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 8),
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
                                const SizedBox(width: 8),
                                Text(
                                  CalculationUtils.formatCurrency(
                                      expense.amount),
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
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: isSubmitting
                                  ? null
                                  : () async {
                                      if (isSubmitting) return;
                                      isSubmitting = true;
                                      setSheetState(() {});
                                      try {
                                        if (!isSimulation) {
                                          await SmsExpenseDetector.instance
                                              .markProcessedToday(
                                            expense.rawText,
                                          );
                                        }
                                        if (sheetCtx.mounted) {
                                          Navigator.of(sheetCtx).pop();
                                        }
                                        onProcessed?.call();
                                      } catch (e) {
                                        if (sheetCtx.mounted) {
                                          setSheetState(
                                              () => isSubmitting = false);
                                        }
                                      }
                                    },
                              child: const Text('Yoksay'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: isSubmitting
                                  ? null
                                  : () async {
                                      if (isSubmitting) return;
                                      isSubmitting = true;
                                      setSheetState(() {});
                                      try {
                                        if (!isSimulation) {
                                          await SmsExpenseDetector.instance
                                              .markProcessedToday(
                                            expense.rawText,
                                          );
                                        }
                                        if (sheetCtx.mounted) {
                                          Navigator.of(sheetCtx).pop();
                                        }
                                        onProcessed?.call();
                                        if (context.mounted) {
                                          pageNavigator?.push(
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  AddTransactionScreen(
                                                initialAmount: expense.amount,
                                                initialCategory:
                                                    expense.category,
                                                initialNote: expense.note,
                                                initialBankOrAccountName:
                                                    expense.bankName,
                                              ),
                                              fullscreenDialog: true,
                                            ),
                                          );
                                        }
                                      } catch (e) {
                                        if (sheetCtx.mounted) {
                                          setSheetState(
                                              () => isSubmitting = false);
                                        }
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
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: isSubmitting
                                  ? null
                                  : () async {
                                      if (isSubmitting) return;
                                      isSubmitting = true;
                                      setSheetState(() {});
                                      final activeMessenger = pageMessenger ??
                                          ScaffoldMessenger.maybeOf(sheetCtx);
                                      final accountsNotifier = sheetRef
                                          .read(accountsProvider.notifier);
                                      final capitalNotifier = sheetRef
                                          .read(capitalProvider.notifier);
                                      try {
                                        var accounts =
                                            sheetRef.read(accountsProvider);
                                        if (accounts.isEmpty) {
                                          await accountsNotifier
                                              .loadAccounts();
                                          if (consumerCtx.mounted) {
                                            accounts =
                                                sheetRef.read(accountsProvider);
                                          }
                                        }

                                        final normalizedBank = expense.bankName
                                            .trim()
                                            .toLowerCase();
                                        AccountItem? matchedAccount;
                                        if (accounts.isNotEmpty) {
                                          if (normalizedBank.isNotEmpty &&
                                              normalizedBank != 'banka') {
                                            matchedAccount = accounts
                                                .cast<AccountItem?>()
                                                .firstWhere(
                                              (a) {
                                                if (a == null) return false;
                                                final accName =
                                                    a.name.toLowerCase();
                                                return accName.contains(
                                                        normalizedBank) ||
                                                    normalizedBank
                                                        .contains(accName);
                                              },
                                              orElse: () => null,
                                            );
                                          }
                                          matchedAccount ??= accounts.first;
                                        }

                                        if (matchedAccount != null) {
                                          await accountsNotifier
                                              .deductFromAccount(
                                            matchedAccount.id,
                                            expense.amount,
                                          );
                                        }

                                        await capitalNotifier.addManualExpense(
                                          category: expense.category,
                                          amount: expense.amount,
                                          note:
                                              '${expense.note}${matchedAccount != null ? " (${matchedAccount.name})" : ""}',
                                        );

                                        if (!isSimulation) {
                                          await SmsExpenseDetector.instance
                                              .markProcessedToday(
                                            expense.rawText,
                                          );
                                        }

                                        if (sheetCtx.mounted) {
                                          Navigator.of(sheetCtx).pop();
                                        }
                                        onProcessed?.call();

                                        activeMessenger?.showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              '${expense.merchant} harcaması (${CalculationUtils.formatCurrency(expense.amount)}) deftere işlendi!',
                                            ),
                                            backgroundColor: AppColors.secondary,
                                          ),
                                        );
                                      } catch (e) {
                                        if (sheetCtx.mounted) {
                                          setSheetState(
                                              () => isSubmitting = false);
                                        }
                                        activeMessenger?.showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              'Harcama işlenirken hata oluştu: $e',
                                            ),
                                            backgroundColor: AppColors.error,
                                          ),
                                        );
                                      }
                                    },
                              child: isSubmitting
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Text(
                                      'Evet, Hemen İşle',
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold),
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
              },
            );
          },
        );
      },
    );
  }

  /// SMS Test & Simülasyon Dialogu
  static Future<void> showSimulationDialog(
    BuildContext context, [
    WidgetRef? ref,
  ]) async {
    final parentMessenger = ScaffoldMessenger.maybeOf(context);
    final submittedText = await showDialog<({String text, String apiKey})>(
      context: context,
      builder: (_) => const _SmsSimulationDialog(),
    );

    if (submittedText == null || submittedText.text.isEmpty) return;

    final expense = await SmsExpenseDetector.instance.parseBankSms(
      submittedText.text,
      geminiApiKey:
          submittedText.apiKey.isNotEmpty ? submittedText.apiKey : null,
    );

    if (!context.mounted) return;
    if (expense != null) {
      await show(
        context,
        ref,
        expense,
        isSimulation: true,
      );
    } else {
      parentMessenger?.showSnackBar(
        const SnackBar(
          content: Text('Metinden harcama bilgisi çıkarılamadı.'),
        ),
      );
    }
  }
}

class _SmsSimulationDialog extends ConsumerStatefulWidget {
  const _SmsSimulationDialog();

  @override
  ConsumerState<_SmsSimulationDialog> createState() =>
      _SmsSimulationDialogState();
}

class _SmsSimulationDialogState extends ConsumerState<_SmsSimulationDialog> {
  late final TextEditingController _textCtrl;

  @override
  void initState() {
    super.initState();
    _textCtrl = TextEditingController(
      text:
          'Akbank kartınız ile MİGROS TİCARET A.Ş. işyerinden 645,50 TL harcama yapılmıştır.',
    );
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Row(
        children: [
          Icon(Icons.sms_outlined, color: AppColors.primary),
          SizedBox(width: 8),
          Flexible(
            child: Text(
              'SMS Harcama Simülasyonu',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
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
            controller: _textCtrl,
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
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('İptal'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
          ),
          onPressed: () {
            final text = _textCtrl.text.trim();
            if (text.isEmpty) return;
            final apiKey = ref.read(authProvider).geminiApiKey;
            Navigator.of(context).pop((text: text, apiKey: apiKey));
          },
          child: const Text('Simüle Et & Analiz Et'),
        ),
      ],
    );
  }
}
