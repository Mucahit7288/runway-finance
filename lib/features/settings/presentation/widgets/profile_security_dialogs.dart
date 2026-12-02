import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/theme_colors.dart';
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
    final messenger = ScaffoldMessenger.maybeOf(context);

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
                    if (isMounted()) {
                      onUpdated();
                      messenger?.showSnackBar(
                        const SnackBar(
                          content: Text('Profil fotoğrafı güncellendi.'),
                          backgroundColor: AppColors.secondary,
                        ),
                      );
                    }
                  }
                } catch (e) {
                  if (isMounted()) {
                    messenger?.showSnackBar(
                      SnackBar(content: Text('Fotoğraf seçilemedi: $e')),
                    );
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
                    if (isMounted()) {
                      onUpdated();
                      messenger?.showSnackBar(
                        const SnackBar(
                          content: Text('Profil fotoğrafı güncellendi.'),
                          backgroundColor: AppColors.secondary,
                        ),
                      );
                    }
                  }
                } catch (e) {
                  if (isMounted()) {
                    messenger?.showSnackBar(
                      SnackBar(content: Text('Kamera açılamadı: $e')),
                    );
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
                    .updateProfile(profileImagePath: '');
                if (isMounted()) {
                  onUpdated();
                  messenger?.showSnackBar(
                    const SnackBar(
                      content: Text('Profil fotoğrafı kaldırıldı'),
                    ),
                  );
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
              'Yeni e-posta adresinize doğrulama bağlantısı gönderilecektir.',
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
              if (newMail.isNotEmpty) {
                onUpdate(newMail);
              }
              Navigator.pop(dialogCtx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Doğrulama bağlantısı yeni e-postaya gönderildi.',
                  ),
                  backgroundColor: AppColors.secondary,
                ),
              );
            },
            child: const Text('Güncelle'),
          ),
        ],
      ),
    ).then((_) => emailCtrl.dispose());
  }

  static void showUpdatePhoneDialog(
    BuildContext context, {
    required String initialPhone,
    required ValueChanged<String> onUpdate,
  }) {
    final phoneCtrl = TextEditingController(text: initialPhone);
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: dialogCtx.cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Telefon Numarasını Güncelle',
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
              'Güvenlik doğrulamaları ve SMS onayları için kullanılacaktır.',
              style: TextStyle(fontSize: 13, color: dialogCtx.textMuted),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: phoneCtrl,
              keyboardType: TextInputType.phone,
              style: TextStyle(color: dialogCtx.textPrimary),
              decoration: InputDecoration(
                filled: true,
                fillColor: dialogCtx.surfaceLowColor,
                prefixIcon:
                    Icon(Icons.call, size: 20, color: dialogCtx.textMuted),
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
              final val = phoneCtrl.text.trim();
              if (val.isNotEmpty) {
                onUpdate(val);
              }
              Navigator.pop(dialogCtx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('SMS doğrulama kodu gönderildi.')),
              );
            },
            child: const Text('Güncelle'),
          ),
        ],
      ),
    ).then((_) => phoneCtrl.dispose());
  }

  static void showPasswordChangeDialog(BuildContext context) {
    final currentPassCtrl = TextEditingController();
    final newPassCtrl = TextEditingController();
    final confirmPassCtrl = TextEditingController();
    bool obscure = true;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          backgroundColor: dialogContext.cardColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            'Giriş Şifresini Değiştir',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: dialogContext.textPrimary,
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Güçlü bir şifre için en az 8 karakter, büyük harf ve rakam kullanın.',
                  style: TextStyle(
                    fontSize: 12,
                    color: dialogContext.textMuted,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: currentPassCtrl,
                  obscureText: obscure,
                  style: TextStyle(color: dialogContext.textPrimary),
                  decoration: InputDecoration(
                    labelText: 'Mevcut Şifre',
                    labelStyle: TextStyle(color: dialogContext.textMuted),
                    filled: true,
                    fillColor: dialogContext.surfaceLowColor,
                    prefixIcon: Icon(Icons.lock_outline,
                        size: 20, color: dialogContext.textMuted),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: newPassCtrl,
                  obscureText: obscure,
                  style: TextStyle(color: dialogContext.textPrimary),
                  decoration: InputDecoration(
                    labelText: 'Yeni Şifre',
                    labelStyle: TextStyle(color: dialogContext.textMuted),
                    filled: true,
                    fillColor: dialogContext.surfaceLowColor,
                    prefixIcon: Icon(Icons.key,
                        size: 20, color: dialogContext.textMuted),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: confirmPassCtrl,
                  obscureText: obscure,
                  style: TextStyle(color: dialogContext.textPrimary),
                  decoration: InputDecoration(
                    labelText: 'Yeni Şifre Tekrar',
                    labelStyle: TextStyle(color: dialogContext.textMuted),
                    filled: true,
                    fillColor: dialogContext.surfaceLowColor,
                    prefixIcon: Icon(
                      Icons.check_circle_outline,
                      size: 20,
                      color: dialogContext.textMuted,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Checkbox(
                      value: !obscure,
                      activeColor: dialogContext.primaryButtonBg,
                      checkColor: dialogContext.primaryButtonFg,
                      onChanged: (v) =>
                          setDialogState(() => obscure = !(v ?? false)),
                    ),
                    Expanded(
                      child: Text(
                        'Şifreleri Göster',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 12, color: dialogContext.textPrimary),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(
                'Vazgeç',
                style: TextStyle(color: dialogContext.textMuted),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: dialogContext.primaryButtonBg,
                foregroundColor: dialogContext.primaryButtonFg,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () {
                if (newPassCtrl.text.isEmpty ||
                    newPassCtrl.text != confirmPassCtrl.text) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Yeni şifreler eşleşmiyor veya boş.'),
                    ),
                  );
                  return;
                }
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Giriş şifresi başarıyla güncellendi.'),
                    backgroundColor: AppColors.secondary,
                  ),
                );
              },
              child: const Text('Şifreyi Güncelle'),
            ),
          ],
        ),
      ),
    ).then((_) {
      currentPassCtrl.dispose();
      newPassCtrl.dispose();
      confirmPassCtrl.dispose();
    });
  }

  static void showPinUpdateDialog(BuildContext context) {
    final pinCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: dialogCtx.cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          '6 Haneli PIN Kodu Değiştir',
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
              'Uygulama açılışında ve para transferlerinde kullanılan güvenlik anahtarıdır.',
              style: TextStyle(fontSize: 13, color: dialogCtx.textMuted),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: pinCtrl,
              obscureText: true,
              maxLength: 6,
              keyboardType: TextInputType.number,
              style: TextStyle(color: dialogCtx.textPrimary),
              decoration: InputDecoration(
                filled: true,
                fillColor: dialogCtx.surfaceLowColor,
                hintText: 'Yeni 6 Haneli PIN',
                hintStyle: TextStyle(color: dialogCtx.textMuted),
                counterText: '',
                prefixIcon:
                    Icon(Icons.pin, size: 20, color: dialogCtx.textMuted),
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
              Navigator.pop(dialogCtx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('6 Haneli PIN kodu başarıyla güncellendi.'),
                  backgroundColor: AppColors.secondary,
                ),
              );
            },
            child: const Text('Kaydet'),
          ),
        ],
      ),
    ).then((_) => pinCtrl.dispose());
  }

  static void showCurrencySelectorSheet(
    BuildContext context, {
    required String selectedCurrency,
    required void Function(String name, String symbol) onSelected,
  }) {
    const currencies = [
      {'code': 'TRY', 'name': 'Türk Lirası (TRY)', 'sym': '₺'},
      {'code': 'USD', 'name': 'ABD Doları (USD)', 'sym': '\$'},
      {'code': 'EUR', 'name': 'Euro (EUR)', 'sym': '€'},
      {'code': 'GBP', 'name': 'İngiliz Sterlini (GBP)', 'sym': '£'},
    ];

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
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: sheetCtx.borderSubtle,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(
              'Varsayılan Para Birimi',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: sheetCtx.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            ...currencies.map((c) {
              final isSel = selectedCurrency == c['name'];
              return ListTile(
                leading: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: sheetCtx.surfaceMidColor,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    c['sym']!,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: sheetCtx.textPrimary,
                    ),
                  ),
                ),
                title: Text(
                  c['name']!,
                  style: TextStyle(
                    fontWeight: isSel ? FontWeight.w700 : FontWeight.w500,
                    color: sheetCtx.textPrimary,
                  ),
                ),
                trailing: isSel
                    ? Icon(Icons.check, color: sheetCtx.accentGreen)
                    : null,
                onTap: () {
                  onSelected(c['name']!, c['sym']!);
                  Navigator.pop(sheetCtx);
                },
              );
            }),
          ],
        ),
      ),
    );
  }

  static void showSignOutAllDevicesSheet(BuildContext context) {
    HapticFeedback.mediumImpact();
    showModalBottomSheet(
      context: context,
      backgroundColor: context.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: sheetCtx.borderSubtle,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: sheetCtx.isDark
                    ? sheetCtx.accentRed.withValues(alpha: 0.16)
                    : AppColors.errorContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.no_accounts,
                size: 28,
                color: sheetCtx.accentRed,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Tüm Diğer Oturumlardan Çıkış Yap',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: sheetCtx.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Bu cihaz dışındaki tüm aktif oturumlar sonlandırılacak. Tekrar giriş yapmaları gerekecektir.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: sheetCtx.textMuted,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(sheetCtx),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: BorderSide(color: sheetCtx.borderSubtle),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      'Vazgeç',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: sheetCtx.textPrimary),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(sheetCtx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Diğer tüm cihazların oturumu kapatıldı.',
                          ),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.error,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Oturumları Kapat',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontWeight: FontWeight.w700),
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

  static Future<bool?> showDisableTwoFactorDialog(BuildContext context) {
    return showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: dialogCtx.cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          '2FA\'yı Devre Dışı Bırak',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: dialogCtx.textPrimary,
          ),
        ),
        content: Text(
          'İki adımlı doğrulamayı kapatmak hesap güvenliğinizi zayıflatacaktır. Devam etmek istiyor musunuz?',
          style: TextStyle(fontSize: 13, color: dialogCtx.textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: Text(
              'Vazgeç',
              style: TextStyle(color: dialogCtx.textPrimary),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: Text(
              'Devre Dışı Bırak',
              style: TextStyle(color: dialogCtx.accentRed),
            ),
          ),
        ],
      ),
    );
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
