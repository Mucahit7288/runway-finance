import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/theme_colors.dart';

// ── Profil Fotoğrafı Seçim Sheet'i ───────────────────────────────────────────

void showLoginImagePickerSheet({
  required BuildContext context,
  required bool hasSelectedImage,
  required ValueChanged<ImageSource> onPickSource,
  required VoidCallback onRemoveImage,
}) {
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          decoration: BoxDecoration(
            color: ctx.cardColor,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: ctx.cardBorder),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: ctx.borderSubtle,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Profil Fotoğrafı Seçin',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: ctx.textPrimary,
                ),
              ),
              const SizedBox(height: 14),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                leading: CircleAvatar(
                  backgroundColor: ctx.surfaceLowColor,
                  child: Icon(Icons.photo_library_outlined,
                      color: ctx.textPrimary),
                ),
                title: Text('Galeriden Seç',
                    style: TextStyle(
                        fontWeight: FontWeight.w600, color: ctx.textPrimary)),
                onTap: () {
                  Navigator.pop(ctx);
                  onPickSource(ImageSource.gallery);
                },
              ),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                leading: CircleAvatar(
                  backgroundColor: ctx.surfaceLowColor,
                  child:
                      Icon(Icons.camera_alt_outlined, color: ctx.textPrimary),
                ),
                title: Text('Kamera ile Çek',
                    style: TextStyle(
                        fontWeight: FontWeight.w600, color: ctx.textPrimary)),
                onTap: () {
                  Navigator.pop(ctx);
                  onPickSource(ImageSource.camera);
                },
              ),
              if (hasSelectedImage)
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  leading: CircleAvatar(
                    backgroundColor: ctx.isDark
                        ? ctx.accentRed.withValues(alpha: 0.16)
                        : AppColors.errorContainer,
                    child: Icon(Icons.delete_outline, color: ctx.accentRed),
                  ),
                  title: Text('Fotoğrafı Kaldır',
                      style: TextStyle(
                          color: ctx.accentRed, fontWeight: FontWeight.w600)),
                  onTap: () {
                    Navigator.pop(ctx);
                    onRemoveImage();
                  },
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

// ── Biyometrik Kimlik Doğrulama Diyaloğu ─────────────────────────────────────

void showLoginBiometricDialog(BuildContext context) {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (dialogCtx) => Center(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 24),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: dialogCtx.cardColor,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 16,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: dialogCtx.isDark
                    ? dialogCtx.accentGreen.withValues(alpha: 0.16)
                    : AppColors.secondaryContainer,
              ),
              child: Icon(
                Icons.fingerprint,
                size: 36,
                color: dialogCtx.accentGreen,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Biyometrik Kimlik Doğrulama',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: dialogCtx.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Parmak izinizi veya yüzünüzü okutun',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: dialogCtx.textMuted),
            ),
          ],
        ),
      ),
    ),
  );
}

// ── Şifre Sıfırlama Sheet'i ──────────────────────────────────────────────────

void showLoginForgotPasswordSheet({
  required BuildContext context,
  required String initialEmail,
  required Future<void> Function(String email) onSendReset,
}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _ForgotPasswordSheet(
      initialEmail: initialEmail,
      onSendReset: onSendReset,
    ),
  );
}

class _ForgotPasswordSheet extends StatefulWidget {
  final String initialEmail;
  final Future<void> Function(String email) onSendReset;

  const _ForgotPasswordSheet({
    required this.initialEmail,
    required this.onSendReset,
  });

  @override
  State<_ForgotPasswordSheet> createState() => _ForgotPasswordSheetState();
}

class _ForgotPasswordSheetState extends State<_ForgotPasswordSheet> {
  late final TextEditingController _resetCtrl;

  @override
  void initState() {
    super.initState();
    _resetCtrl = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _resetCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: context.cardBorder),
    );
    final focusedBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: context.accentGreen, width: 1.5),
    );

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          12,
          0,
          12,
          MediaQuery.of(context).viewInsets.bottom + 12,
        ),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          decoration: BoxDecoration(
            color: context.cardColor,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: context.cardBorder),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: context.borderSubtle,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Şifre / PIN Sıfırlama',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: context.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Kayıtlı e-posta adresinize güvenlik sıfırlama bağlantısı gönderilecektir.',
                style: TextStyle(
                  fontSize: 13,
                  color: context.textMuted,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _resetCtrl,
                keyboardType: TextInputType.emailAddress,
                style: TextStyle(color: context.textPrimary),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: context.surfaceLowColor,
                  prefixIcon: Icon(Icons.mail_outline,
                      size: 20, color: context.textMuted),
                  hintText: 'E-posta adresiniz',
                  hintStyle: TextStyle(color: context.textMuted),
                  border: inputBorder,
                  enabledBorder: inputBorder,
                  focusedBorder: focusedBorder,
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: context.primaryButtonBg,
                    foregroundColor: context.primaryButtonFg,
                    shape: const StadiumBorder(),
                    elevation: 0,
                  ),
                  onPressed: () async {
                    final email = _resetCtrl.text.trim();
                    Navigator.pop(context);
                    await widget.onSendReset(email);
                  },
                  child: const Text(
                    'Sıfırlama Bağlantısı Gönder',
                    style: TextStyle(fontWeight: FontWeight.w700),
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
