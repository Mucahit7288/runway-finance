import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/theme_colors.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../../auth/providers/security_lock_provider.dart';
import '../profile_security_screen.dart';

/// Kullanıcı profil özeti kartı.
class SettingsProfileCard extends ConsumerWidget {
  const SettingsProfileCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider);
    final userName = user.name.isNotEmpty ? user.name : 'Kullanıcı Hesabı';
    final userEmail = user.email.isNotEmpty ? user.email : 'Hesap Ayarları';
    final imagePath = user.profileImagePath;
    final hasImage = user.hasProfileImage;

    return Material(
      color: context.cardColor,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const ProfileSecurityScreen()),
          );
        },
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: context.isDark
                  ? context.borderSubtle
                  : AppColors.surfaceVariant.withValues(alpha: 0.7),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.025),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              _ProfileAvatar(
                userName: userName,
                imagePath: imagePath,
                hasImage: hasImage,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      userName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: context.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      userEmail,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        color: context.textMuted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        _StatusPill(
                          label: 'Aktif Hesap',
                          backgroundColor: context.isDark
                              ? context.accentGreen.withValues(alpha: 0.18)
                              : AppColors.secondaryFixed,
                          textColor: context.isDark
                              ? context.accentGreen
                              : AppColors.onSurface,
                        ),
                        if (user.isFirebaseLinked)
                          _StatusPill(
                            label: 'Bulut',
                            icon: Icons.cloud_done,
                            backgroundColor: context.isDark
                                ? context.surfaceMidColor
                                : AppColors.surfaceContainerHigh,
                            textColor: context.accentGreen,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: context.surfaceLowColor,
                ),
                child: Icon(
                  Icons.chevron_right,
                  size: 20,
                  color: context.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileAvatar extends StatelessWidget {
  final String userName;
  final String? imagePath;
  final bool hasImage;

  const _ProfileAvatar({
    required this.userName,
    required this.imagePath,
    required this.hasImage,
  });

  Widget _initialFallback(BuildContext context) {
    final initial = userName.isNotEmpty
        ? userName.substring(0, 1).toUpperCase()
        : 'K';
    return Center(
      child: Text(
        initial,
        style: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.bold,
          color: context.accentPrimary,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          width: 54,
          height: 54,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: context.isDark
                ? context.surfaceMidColor
                : AppColors.surfaceContainerHigh,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: hasImage && imagePath != null
              ? ClipOval(
                  child: Image.file(
                    File(imagePath!),
                    width: 54,
                    height: 54,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => _initialFallback(context),
                  ),
                )
              : _initialFallback(context),
        ),
        Positioned(
          bottom: 0,
          right: 0,
          child: Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: context.accentGreen,
              border: Border.all(
                color: context.cardColor,
                width: 2,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Color backgroundColor;
  final Color textColor;

  const _StatusPill({
    required this.label,
    this.icon,
    required this.backgroundColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: textColor),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: textColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Gerçek `securityLockProvider` durumuna bağlı dinamik güvenlik banner'ı.
class SettingsSecurityBanner extends ConsumerWidget {
  final VoidCallback? onTap;

  const SettingsSecurityBanner({super.key, this.onTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lockState = ref.watch(securityLockProvider);
    final bool hasBio = lockState.biometricEnabled;
    final bool hasPin = lockState.pinEnabled && lockState.hasPin;
    final bool isProtected = hasBio || hasPin;

    final String title;
    final String subtitle;
    if (hasBio && hasPin) {
      title = 'Biyometrik / PIN Kilidi Aktif';
      subtitle = 'Çift katmanlı uygulama kilidi devrede';
    } else if (hasBio) {
      title = 'Biyometrik Kilit Aktif';
      subtitle = 'Parmak izi veya yüz tanıma ile korunuyor';
    } else if (hasPin) {
      title = 'PIN Kilidi Aktif';
      subtitle = '4 haneli güvenlik PIN kodu devrede';
    } else {
      title = 'Uygulama Kilidi Kapalı — Güvenlik için açın';
      subtitle = 'Biyometrik kilit veya 4 haneli PIN belirleyin';
    }

    final Color amberAccent =
        context.isDark ? AppColors.warning : AppColors.onWarningContainer;
    final Color accentColor = isProtected ? context.accentGreen : amberAccent;
    final Color iconBgColor = isProtected
        ? (context.isDark
            ? context.accentGreen.withValues(alpha: 0.18)
            : AppColors.secondaryFixed.withValues(alpha: 0.4))
        : AppColors.warning.withValues(alpha: 0.14);
    final Color borderColor = isProtected
        ? context.accentGreen.withValues(alpha: 0.18)
        : AppColors.warning.withValues(alpha: 0.35);
    final Color badgeBgColor = isProtected
        ? (context.isDark
            ? context.accentGreen.withValues(alpha: 0.18)
            : AppColors.secondaryFixed.withValues(alpha: 0.45))
        : AppColors.warning.withValues(alpha: 0.14);

    return Material(
      color: context.cardColor,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderColor),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.025),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: iconBgColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  isProtected
                      ? Icons.verified_user_rounded
                      : Icons.gpp_maybe_outlined,
                  size: 22,
                  color: accentColor,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: context.textPrimary,
                      ),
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
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: badgeBgColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  isProtected ? 'Aktif' : 'Kapalı',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: accentColor,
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
