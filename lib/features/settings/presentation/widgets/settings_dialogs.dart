import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/providers/settings_provider.dart';
import '../../../../services/smart_notification_service.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../../dashboard/providers/capital_provider.dart';
import 'settings_modals.dart';

/// Ayarlar ekranı için modal bottom sheet ve dialog yardımcıları.
class SettingsDialogs {
  const SettingsDialogs._();

  static void showPinChangeSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const SettingsPinChangeSheet(),
    );
  }

  static void showCurrencySheet(
    BuildContext context, {
    required String currentCode,
    required void Function(String code, String symbol) onSelected,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SettingsCurrencySheet(
        currentCode: currentCode,
        onSelected: (code, sym) {
          onSelected(code, sym);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Para birimi $code ($sym) olarak ayarlandı.'),
              backgroundColor: AppColors.secondary,
            ),
          );
        },
      ),
    );
  }

  static void showSpendingLimitsSheet(BuildContext context, WidgetRef ref) {
    final capState = ref.read(capitalProvider);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SettingsSpendingLimitsSheet(
        currentDaily: capState.dailySpendingLimit,
        currentMonthly: capState.monthlySpendingLimit,
        onSave: (daily, monthly) {
          ref
              .read(capitalProvider.notifier)
              .setSpendingLimits(daily: daily, monthly: monthly);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Harcama limitleri başarıyla güncellendi! ✓'),
              backgroundColor: AppColors.secondary,
            ),
          );
        },
      ),
    );
  }

  static void showLanguageSheet(BuildContext context, WidgetRef ref) {
    final currentLang =
        ref.read(settingsProvider).language == 'en' ? 'English' : 'Türkçe';
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SettingsLanguageSheet(
        currentLanguage: currentLang,
        onSelected: (lang) {
          final code = lang == 'English' ? 'en' : 'tr';
          ref.read(settingsProvider.notifier).setLanguage(code);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Uygulama dili $lang olarak güncellendi.'),
              backgroundColor: AppColors.secondary,
            ),
          );
        },
      ),
    );
  }

  static void showThemeSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const SettingsThemeSheet(),
    );
  }

  static void showBackupSheet(BuildContext context, CapitalState state) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SettingsBackupSheet(state: state),
    );
  }

  static void showGeminiApiKeyDialog(BuildContext context, WidgetRef ref) {
    final currentKey = ref.read(authProvider).geminiApiKey;
    final controller = TextEditingController(text: currentKey);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerLowest,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.auto_awesome, color: AppColors.primary),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Gemini API Anahtarı',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Banka ekran görüntülerinden ve dekontlardan otomatik veri okumak için Google Gemini API anahtarınızı girin.',
              style: TextStyle(fontSize: 13, color: AppColors.onSurfaceVariant),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: controller,
              obscureText: true,
              decoration: InputDecoration(
                labelText: 'API Key (AIzaSy...)',
                hintText: 'API anahtarınızı yapıştırın',
                filled: true,
                fillColor: AppColors.surfaceContainerLow,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Google AI Studio üzerinden ücretsiz API anahtarı alabilirsiniz.',
              style: TextStyle(fontSize: 11, color: AppColors.onSurfaceVariant),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'İptal',
              style: TextStyle(color: AppColors.onSurfaceVariant),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              final newKey = controller.text.trim();
              await ref.read(authProvider.notifier).setGeminiApiKey(newKey);
              if (ctx.mounted) {
                Navigator.pop(ctx);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Gemini API anahtarı güncellendi.'),
                      backgroundColor: AppColors.secondary,
                    ),
                  );
                }
              }
            },
            child: const Text('Kaydet'),
          ),
        ],
      ),
    ).then((_) => controller.dispose());
  }

  static Future<bool?> showSignOutConfirmDialog(BuildContext context) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerLowest,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Oturumu Kapat',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: const Text(
          'Oturumunuz kapatılacak ve giriş ekranına yönlendirileceksiniz. Devam etmek istiyor musunuz?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              'Vazgeç',
              style: TextStyle(color: AppColors.onSurfaceVariant),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Çıkış Yap'),
          ),
        ],
      ),
    );
  }

  static Future<void> handleSmartNotificationTest(
    BuildContext context,
    CapitalState state,
  ) async {
    final now = DateTime.now();
    final todayCount = state.recentTransactions.where((t) {
      return t.date.year == now.year &&
          t.date.month == now.month &&
          t.date.day == now.day;
    }).length;

    await SmartNotificationService.instance
        .sendDailyOrMonthlySummaryNotification(
      todaySpent: state.todayTotalExpense,
      todayTxCount: todayCount,
      monthSpent: state.currentMonthTotalExpense,
      force: true,
    );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Akıllı sistem bildirimi gönderildi!'),
          backgroundColor: AppColors.secondary,
        ),
      );
    }
  }

  static void exportTransactionsCsv(BuildContext context, CapitalState state) {
    final rows = <String>['Tarih,Kategori,Tutar,Not'];
    for (final t in state.recentTransactions) {
      final date =
          '${t.date.day.toString().padLeft(2, '0')}.${t.date.month.toString().padLeft(2, '0')}.${t.date.year}';
      final note = (t.note ?? '').replaceAll(',', ';');
      rows.add('$date,${t.category},${t.amount.toStringAsFixed(2)},$note');
    }
    Clipboard.setData(ClipboardData(text: rows.join('\n')));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('CSV verisi panoya kopyalandı!'),
        backgroundColor: AppColors.secondary,
      ),
    );
  }
}
