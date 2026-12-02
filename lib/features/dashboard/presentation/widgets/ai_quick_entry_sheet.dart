import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/theme_colors.dart';
import '../../../../services/ai_vision_service.dart';
import '../../../../widgets/bulk_sms_import_sheet.dart';
import '../../../../widgets/sms_expense_prompt_dialog.dart';
import '../../../../widgets/voice_command_sheet.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../../transactions/presentation/add_transaction_screen.dart';

/// Dashboard "Sesli / AI" ve 4x1 Android Widget "AI" aksiyonlarının ortak alt menüsü.
class AiQuickEntrySheet {
  AiQuickEntrySheet._();

  static Future<void> show(BuildContext context, WidgetRef ref) {
    HapticFeedback.selectionClick();
    final hostNavigator = Navigator.of(context);
    final hostMessenger = ScaffoldMessenger.maybeOf(context);

    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: sheetCtx.borderSubtle,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Yapay Zeka & Hızlı Giriş',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: sheetCtx.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Sesli komut, fiş tarama veya banka SMS metni ile harcamanızı anında işleyin.',
                  style: TextStyle(
                    fontSize: 12,
                    color: sheetCtx.textMuted,
                  ),
                ),
                const SizedBox(height: 16),
                _SheetOptionTile(
                  icon: Icons.mic_outlined,
                  iconColor: sheetCtx.accentGreen,
                  title: 'Sesli Harcama Girişi',
                  subtitle:
                      'Konuşarak tutar, kategori ve banka bilgisini otomatik doldurun',
                  trailingBadge: null,
                  onTap: () {
                    Navigator.pop(sheetCtx);
                    VoiceCommandSheet.show(context, ref);
                  },
                ),
                Divider(height: 1, color: sheetCtx.borderSubtle),
                _SheetOptionTile(
                  icon: Icons.camera_alt_outlined,
                  iconColor: sheetCtx.textPrimary,
                  title: 'Kamerayla Fiş / POS Slibi Çek',
                  subtitle:
                      'Fiziksel fişin fotoğrafını çek; tutarı Gemini AI ve cihaz içi OCR okusun',
                  onTap: () {
                    Navigator.pop(sheetCtx);
                    _pickAndScanImage(
                      context: context,
                      ref: ref,
                      navigator: hostNavigator,
                      messenger: hostMessenger,
                      source: ImageSource.camera,
                    );
                  },
                ),
                Divider(height: 1, color: sheetCtx.borderSubtle),
                _SheetOptionTile(
                  icon: Icons.document_scanner_outlined,
                  iconColor: sheetCtx.textPrimary,
                  title: 'Galeriden Ekran Görüntüsü / Fiş Tara',
                  subtitle:
                      'Gemini AI ve cihaz içi OCR ile dekont veya fiş tutarını oku',
                  onTap: () {
                    Navigator.pop(sheetCtx);
                    _pickAndScanImage(
                      context: context,
                      ref: ref,
                      navigator: hostNavigator,
                      messenger: hostMessenger,
                    );
                  },
                ),
                Divider(height: 1, color: sheetCtx.borderSubtle),
                _SheetOptionTile(
                  icon: Icons.sms_outlined,
                  iconColor: sheetCtx.accentGreen,
                  title: 'Banka SMS Metni Simüle Et',
                  subtitle:
                      'Banka harcama bildirim metnini yapıştırarak anında test et',
                  onTap: () {
                    Navigator.pop(sheetCtx);
                    SmsExpensePromptDialog.showSimulationDialog(context, ref);
                  },
                ),
                Divider(height: 1, color: sheetCtx.borderSubtle),
                _SheetOptionTile(
                  icon: Icons.playlist_add_check_rounded,
                  iconColor: sheetCtx.accentGreen,
                  title: 'Toplu SMS / Ekstre Yapıştır',
                  subtitle:
                      'Birden fazla banka SMS veya ekstre satırını tek seferde içe aktar',
                  onTap: () {
                    Navigator.pop(sheetCtx);
                    BulkSmsImportSheet.show(context);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  static Future<void> _pickAndScanImage({
    required BuildContext context,
    required WidgetRef ref,
    required NavigatorState navigator,
    required ScaffoldMessengerState? messenger,
    ImageSource source = ImageSource.gallery,
  }) async {
    final picker = ImagePicker();
    final XFile? picked;
    try {
      picked = await picker.pickImage(source: source);
    } catch (_) {
      messenger?.showSnackBar(
        const SnackBar(
          content: Text('Görsel seçilemedi. Kamera/galeri iznini kontrol edin.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }
    if (picked == null || !context.mounted) return;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: Card(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Fiş ve ekran görüntüsü inceleniyor...'),
              ],
            ),
          ),
        ),
      ),
    );

    final apiKey = ref.read(authProvider).geminiApiKey;
    final res = await AiVisionService.instance.analyzeExpenseScreenshot(
      image: File(picked.path),
      apiKey: apiKey,
    );

    if (!context.mounted) return;
    navigator.pop();

    final amt = (res['amount'] as num?)?.toDouble() ?? 0.0;
    final cat = res['category']?.toString();
    final title = res['title']?.toString();
    final bank = res['bankOrAccountName']?.toString();

    if (amt <= 0) {
      messenger?.showSnackBar(
        SnackBar(
          content: Text(
            res['note']?.toString().isNotEmpty == true
                ? res['note'].toString()
                : 'Tutar otomatik okunamadı, lütfen tutarı manuel girin.',
          ),
          backgroundColor: AppColors.error,
        ),
      );
    }

    await navigator.push(
      MaterialPageRoute(
        builder: (_) => AddTransactionScreen(
          initialType: TxType.expense,
          initialAmount: amt > 0 ? amt : null,
          initialCategory: cat,
          initialNote: title,
          initialBankOrAccountName: bank,
        ),
        fullscreenDialog: true,
      ),
    );
  }
}

class _SheetOptionTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final String? trailingBadge;
  final VoidCallback onTap;

  const _SheetOptionTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    this.trailingBadge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 60),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: context.surfaceLowColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: iconColor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              color: context.textPrimary,
                            ),
                          ),
                        ),
                        if (trailingBadge != null) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: context.surfaceLowColor,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              trailingBadge!,
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: context.textMuted,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: context.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.chevron_right,
                size: 18,
                color: context.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
