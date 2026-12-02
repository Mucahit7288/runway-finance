import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/theme_colors.dart';
import '../features/auth/providers/auth_provider.dart';
import '../features/settings/presentation/profile_security_screen.dart';

/// Tüm ekranların AppBar sağ üstünde paylaşılan, aktif kullanıcı profil fotoğrafı
/// veya baş harfleriyle canlı senkronize profil avatarı butonu.
class AppProfileAvatarButton extends ConsumerWidget {
  final VoidCallback? onTap;
  final String tooltip;
  final double size;

  const AppProfileAvatarButton({
    super.key,
    this.onTap,
    this.tooltip = 'Profil ve Güvenlik',
    this.size = 36,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);

    return Semantics(
      button: true,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(24),
            onTap: () {
              HapticFeedback.selectionClick();
              if (onTap != null) {
                onTap!();
              } else {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const ProfileSecurityScreen(),
                  ),
                );
              }
            },
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              child: Center(
                child: Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: context.primaryButtonBg,
                    border: Border.all(
                      color: context.borderSubtle.withValues(alpha: 0.45),
                      width: 1,
                    ),
                    image: auth.hasProfileImage
                        ? DecorationImage(
                            image: FileImage(File(auth.profileImagePath!)),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: !auth.hasProfileImage
                      ? Center(
                          child: Text(
                            auth.initials,
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: size * 0.34,
                              fontWeight: FontWeight.w700,
                              color: context.primaryButtonFg,
                            ),
                          ),
                        )
                      : null,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
