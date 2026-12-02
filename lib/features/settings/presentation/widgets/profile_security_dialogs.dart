import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/theme_colors.dart';
import '../../../../core/utils/app_toast.dart';
import '../../../auth/providers/auth_provider.dart';

/// Profil ve güvenlik ekranına ait dialog ve bottom sheet yardımcıları.
class ProfileSecurityDialogs {
  const ProfileSecurityDialogs._();

  static void showChangePhotoSheet(
    BuildContext context,
    WidgetRef ref, {
    required bool Function() isMounted,
    required VoidCallback onUpdated,
  }) {
    HapticFeedback.lightImpact();
    final picker = ImagePicker();

    showModalBottomSheet(
      context: context,
      backgroundColor: context.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: sheetCtx.borderSubtle,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Text(
              'Profil Fotoğrafını Değiştir',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: sheetCtx.textPrimary,
              ),
            ),
            const SizedBox(height: 16),
            _SheetActionTile(
              icon: Icons.photo_library_outlined,
              label: 'Galeriden Seç',
              onTap: () async {
                Navigator.pop(sheetCtx);
                try {
                  final picked =
                      await picker.pickImage(source: ImageSource.gallery);
                  if (picked != null) {
                    await ref
                        .read(authProvider.notifier)
                        .updateProfile(profileImagePath: picked.path);
                    if (isMounted() && context.mounted) {
                      onUpdated();
                      AppToast.showSuccess(
                        context,
                        'Profil fotoğrafı güncellendi.',
                      );
                    }
                  }
                } catch (e) {
                  if (isMounted() && context.mounted) {
                    AppToast.showError(context, 'Fotoğraf seçilemedi: $e');
                  }
                }
              },
            ),
            _SheetActionTile(
              icon: Icons.photo_camera_outlined,
              label: 'Kamera ile Çek',
              onTap: () async {
                Navigator.pop(sheetCtx);
                try {
                  final picked =
                      await picker.pickImage(source: ImageSource.camera);
                  if (picked != null) {
                    await ref
                        .read(authProvider.notifier)
                        .updateProfile(profileImagePath: picked.path);
                    if (isMounted() && context.mounted) {
                      onUpdated();
                      AppToast.showSuccess(
                        context,
                        'Profil fotoğrafı güncellendi.',
                      );
                    }
                  }
                } catch (e) {
                  if (isMounted() && context.mounted) {
                    AppToast.showError(context, 'Kamera açılamadı: $e');
                  }
                }
              },
            ),
            _SheetActionTile(
              icon: Icons.delete_outline,
              label: 'Mevcut Fotoğrafı Kaldır',
              textColor: sheetCtx.accentRed,
              iconColor: sheetCtx.accentRed,
              onTap: () async {
                Navigator.pop(sheetCtx);
                await ref
                    .read(authProvider.notifier)
                    .updateProfile(clearImage: true);
                if (isMounted() && context.mounted) {
                  onUpdated();
                  AppToast.showInfo(context, 'Profil fotoğrafı kaldırıldı.');
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  static void showUpdateEmailDialog(
    BuildContext context, {
    required String initialEmail,
    required ValueChanged<String> onUpdate,
  }) {
    final emailCtrl = TextEditingController(text: initialEmail);
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: dialogCtx.cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'E-posta Adresini Güncelle',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: dialogCtx.textPrimary,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Profilinizde görüntülenecek yerel e-posta adresini düzenleyin.',
              style: TextStyle(fontSize: 13, color: dialogCtx.textMuted),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: emailCtrl,
              keyboardType: TextInputType.emailAddress,
              style: TextStyle(color: dialogCtx.textPrimary),
              decoration: InputDecoration(
                filled: true,
                fillColor: dialogCtx.surfaceLowColor,
                prefixIcon: Icon(Icons.mail_outline,
                    size: 20, color: dialogCtx.textMuted),
                hintText: 'yeni.eposta@ornek.com',
                hintStyle: TextStyle(color: dialogCtx.textMuted),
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
            onPressed: () => Navigator.pop(dialogCtx),
            child: Text(
              'Vazgeç',
              style: TextStyle(color: dialogCtx.textMuted),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: dialogCtx.primaryButtonBg,
              foregroundColor: dialogCtx.primaryButtonFg,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () {
              final newMail = emailCtrl.text.trim();
              if (newMail.isEmpty || !newMail.contains('@')) {
                AppToast.showWarning(
                  context,
                  'Lütfen geçerli bir e-posta adresi girin.',
                );
                return;
              }
              onUpdate(newMail);
              Navigator.pop(dialogCtx);
              AppToast.showSuccess(
                context,
                'E-posta güncellendi. Kaydet butonuna basarak onaylayın.',
              );
            },
            child: const Text('Güncelle'),
          ),
        ],
      ),
    ).then((_) => emailCtrl.dispose());
  }
}

class _SheetActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? textColor;
  final Color? iconColor;
  final VoidCallback onTap;

  const _SheetActionTile({
    required this.icon,
    required this.label,
    this.textColor,
    this.iconColor,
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
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          child: Row(
            children: [
              Icon(icon, size: 22, color: iconColor ?? context.textMuted),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: textColor ?? context.textPrimary,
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
