import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/constants/app_colors.dart';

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
    builder: (ctx) => Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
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
          const SizedBox(height: 16),
          const Text(
            'Profil Fotoğrafı Seçin',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 16),
          ListTile(
            leading: const CircleAvatar(
              backgroundColor: AppColors.surfaceContainerHigh,
              child: Icon(Icons.photo_library_outlined,
                  color: AppColors.onSurface),
            ),
            title: const Text('Galeriden Seç',
                style: TextStyle(fontWeight: FontWeight.w600)),
            onTap: () {
              Navigator.pop(ctx);
              onPickSource(ImageSource.gallery);
            },
          ),
          ListTile(
            leading: const CircleAvatar(
              backgroundColor: AppColors.surfaceContainerHigh,
              child:
                  Icon(Icons.camera_alt_outlined, color: AppColors.onSurface),
            ),
            title: const Text('Kamera ile Çek',
                style: TextStyle(fontWeight: FontWeight.w600)),
            onTap: () {
              Navigator.pop(ctx);
              onPickSource(ImageSource.camera);
            },
          ),
          if (hasSelectedImage)
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppColors.errorContainer,
                child: Icon(Icons.delete_outline, color: AppColors.error),
              ),
              title: const Text('Fotoğrafı Kaldır',
                  style: TextStyle(
                      color: AppColors.error, fontWeight: FontWeight.w600)),
              onTap: () {
                Navigator.pop(ctx);
                onRemoveImage();
              },
            ),
        ],
      ),
    ),
  );
}

// ── Biyometrik Kimlik Doğrulama Diyaloğu ─────────────────────────────────────

void showLoginBiometricDialog(BuildContext context) {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (_) => Center(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 24),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLowest,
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
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.secondaryContainer,
              ),
              child: const Icon(
                Icons.fingerprint,
                size: 36,
                color: AppColors.secondary,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Biyometrik Kimlik Doğrulama',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Parmak izinizi veya yüzünüzü okutun',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppColors.onSurfaceVariant),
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
    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        top: 16,
        left: 20,
        right: 20,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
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
          const SizedBox(height: 16),
          const Text(
            'Şifre / PIN Sıfırlama',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Kayıtlı e-posta adresinize güvenlik sıfırlama bağlantısı gönderilecektir.',
            style: TextStyle(
              fontSize: 13,
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _resetCtrl,
            keyboardType: TextInputType.emailAddress,
            decoration: InputDecoration(
              filled: true,
              fillColor: AppColors.surfaceContainerLow,
              prefixIcon: const Icon(Icons.mail_outline, size: 20),
              hintText: 'E-posta adresiniz',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.onSurface,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () async {
                final email = _resetCtrl.text.trim();
                Navigator.pop(context);
                await widget.onSendReset(email);
              },
              child: const Text('Bağlantı Gönder'),
            ),
          ),
        ],
      ),
    );
  }
}
