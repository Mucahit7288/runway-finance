import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/theme_colors.dart';
import '../../../../main.dart' show currentTabProvider;
import '../../../auth/providers/auth_provider.dart';
import '../notifications_screen.dart';

/// Minimalist Dashboard üst başlığı: selamlama + canlı durum + cüzdan/bildirim/profil aksiyonları.
class DashboardHeader extends ConsumerWidget {
  const DashboardHeader({super.key});

  String _timeGreeting(String userName) {
    final hour = DateTime.now().hour;
    final greeting = (hour >= 6 && hour < 12)
        ? 'Günaydın'
        : (hour >= 12 && hour < 18)
            ? 'İyi Günler'
            : (hour >= 18 && hour < 22)
                ? 'İyi Akşamlar'
                : 'İyi Geceler';
    final trimmed = userName.trim();
    if (trimmed.isNotEmpty) {
      return '$greeting, $trimmed';
    }
    return greeting;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      _timeGreeting(auth.name),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                        color: context.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Semantics(
                    label: 'Aktif durum',
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: context.accentGreen,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                'Finansal durumunuz kontrol altında.',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  color: context.textMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        _HeaderIconAction(
          icon: Icons.account_balance_wallet_outlined,
          semanticsLabel: 'Cüzdanım',
          onTap: () {
            HapticFeedback.selectionClick();
            ref.read(currentTabProvider.notifier).state = 0;
          },
        ),
        const SizedBox(width: 8),
        _HeaderIconAction(
          icon: Icons.notifications_outlined,
          semanticsLabel: 'Bildirimler',
          onTap: () {
            HapticFeedback.selectionClick();
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const NotificationsScreen()),
            );
          },
        ),
        const SizedBox(width: 8),
        Semantics(
          button: true,
          label: 'Profil ve Ayarlar',
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(24),
              onTap: () {
                HapticFeedback.selectionClick();
                ref.read(currentTabProvider.notifier).state = 4;
              },
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                child: Center(
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: context.primaryButtonBg,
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
                                fontSize: 12,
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
      ],
    );
  }
}

class _HeaderIconAction extends StatelessWidget {
  final IconData icon;
  final String semanticsLabel;
  final VoidCallback onTap;

  const _HeaderIconAction({
    required this.icon,
    required this.semanticsLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticsLabel,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            child: Center(
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: context.cardColor,
                  border: Border.all(
                    color: context.isDark
                        ? context.borderSubtle
                        : AppColors.surfaceVariant,
                  ),
                ),
                child: Icon(
                  icon,
                  size: 19,
                  color: context.textPrimary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
