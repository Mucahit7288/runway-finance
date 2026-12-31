import 'dart:io';
import 'package:flutter/material.dart';

import '../../../../core/theme/theme_colors.dart';

// ── Kayıt Ol Bölümü (Ad-Soyad, E-posta, Şifre, Profil Fotoğrafı) ─────────────

class LoginRegisterForm extends StatelessWidget {
  final TextEditingController nameCtrl;
  final TextEditingController emailCtrl;
  final TextEditingController passwordCtrl;
  final File? selectedProfileImage;
  final bool obscurePassword;
  final bool isLoading;
  final VoidCallback onPickImage;
  final VoidCallback onToggleObscure;
  final VoidCallback onSubmit;

  const LoginRegisterForm({
    super.key,
    required this.nameCtrl,
    required this.emailCtrl,
    required this.passwordCtrl,
    required this.selectedProfileImage,
    required this.obscurePassword,
    required this.isLoading,
    required this.onPickImage,
    required this.onToggleObscure,
    required this.onSubmit,
  });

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

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.cardBorder),
        boxShadow: [
          BoxShadow(
            color:
                Colors.black.withValues(alpha: context.isDark ? 0.16 : 0.03),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Profil Fotoğrafı Seçici
          GestureDetector(
            onTap: onPickImage,
            child: Stack(
              children: [
                Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: context.surfaceLowColor,
                    border: Border.all(
                      color: context.accentGreen.withValues(alpha: 0.4),
                      width: 2,
                    ),
                    image: selectedProfileImage != null
                        ? DecorationImage(
                            image: FileImage(selectedProfileImage!),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: selectedProfileImage == null
                      ? Icon(
                          Icons.person_outline_rounded,
                          size: 40,
                          color: context.textMuted,
                        )
                      : null,
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: context.heroBg,
                      border: Border.all(color: context.cardColor, width: 2),
                    ),
                    child: Icon(
                      Icons.camera_alt_rounded,
                      size: 14,
                      color: context.heroAccentBg,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Profil Fotoğrafı Ekle (Opsiyonel)',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: context.textMuted,
            ),
          ),

          const SizedBox(height: 18),

          // Ad Soyad
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'AD SOYAD',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.7,
                color: context.textMuted,
              ),
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: nameCtrl,
            textCapitalization: TextCapitalization.words,
            style: TextStyle(fontSize: 14, color: context.textPrimary),
            decoration: InputDecoration(
              filled: true,
              fillColor: context.surfaceLowColor,
              prefixIcon:
                  Icon(Icons.person_outline, size: 20, color: context.textMuted),
              hintText: 'Adınız Soyadınız',
              hintStyle: TextStyle(color: context.textMuted),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              border: inputBorder,
              enabledBorder: inputBorder,
              focusedBorder: focusedBorder,
            ),
          ),

          const SizedBox(height: 14),

          // E-posta
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'E-POSTA ADRESİ',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.7,
                color: context.textMuted,
              ),
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: emailCtrl,
            keyboardType: TextInputType.emailAddress,
            style: TextStyle(fontSize: 14, color: context.textPrimary),
            decoration: InputDecoration(
              filled: true,
              fillColor: context.surfaceLowColor,
              prefixIcon:
                  Icon(Icons.mail_outline, size: 20, color: context.textMuted),
              hintText: 'ornek@eposta.com',
              hintStyle: TextStyle(color: context.textMuted),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              border: inputBorder,
              enabledBorder: inputBorder,
              focusedBorder: focusedBorder,
            ),
          ),

          const SizedBox(height: 14),

          // Şifre
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'GÜVENLİK ŞİFRESİ',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.7,
                color: context.textMuted,
              ),
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: passwordCtrl,
            obscureText: obscurePassword,
            style: TextStyle(fontSize: 14, color: context.textPrimary),
            decoration: InputDecoration(
              filled: true,
              fillColor: context.surfaceLowColor,
              prefixIcon:
                  Icon(Icons.lock_outline, size: 20, color: context.textMuted),
              hintText: 'En az 6 karakter',
              hintStyle: TextStyle(color: context.textMuted),
              suffixIcon: IconButton(
                icon: Icon(
                  obscurePassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 20,
                  color: context.textMuted,
                ),
                onPressed: onToggleObscure,
              ),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              border: inputBorder,
              enabledBorder: inputBorder,
              focusedBorder: focusedBorder,
            ),
          ),

          const SizedBox(height: 20),

          // Kayıt Ol Butonu (v3.0 Stadium Pill)
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: context.primaryButtonBg,
                foregroundColor: context.primaryButtonFg,
                shape: const StadiumBorder(),
                elevation: 0,
              ),
              onPressed: isLoading ? null : onSubmit,
              child: isLoading
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: context.primaryButtonFg,
                      ),
                    )
                  : const Text(
                      'Hesap Oluştur ve Başla',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
