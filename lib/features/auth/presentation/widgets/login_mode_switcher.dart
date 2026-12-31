import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/theme_colors.dart';
import '../../../../core/utils/sound_service.dart';
import '../../../../core/widgets/leita_design_system.dart';

// ── 1. v3.0 Forest-Hero Marka Başlığı & Sekme Anahtarı ────────────────────────

class LoginBrandHeader extends StatelessWidget {
  final int authMode;
  final ValueChanged<int>? onModeChanged;

  const LoginBrandHeader({
    super.key,
    this.authMode = 0,
    this.onModeChanged,
  });

  @override
  Widget build(BuildContext context) {
    final headline =
        authMode == 0 ? 'Tekrar hoş geldin.' : 'Finansal kontrolü eline al.';
    final subtitle = authMode == 0
        ? 'Hesapların ve bütçen seni bekliyor.'
        : 'Tüm hesapların tek bir güvenli alanda.';

    return LeitaHeroCard(
      darkHero: true,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: context.heroAccentBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.account_balance_wallet_rounded,
                  color: context.heroAccentFg,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'LeitaWalleT',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                    color: context.heroFg,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: context.heroPillBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'GÜVENLİ CÜZDAN',
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.7,
                    color: context.heroMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.14),
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              ),
            ),
            child: Column(
              key: ValueKey<int>(authMode),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  headline,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.6,
                    color: context.heroFg,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 13,
                    color: context.heroMuted,
                  ),
                ),
              ],
            ),
          ),
          if (onModeChanged != null) ...[
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(50),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _HeroTabPill(
                      label: 'Giriş Yap',
                      icon: Icons.login_rounded,
                      isSelected: authMode == 0,
                      onTap: () {
                        if (authMode != 0) {
                          HapticFeedback.selectionClick();
                          AppSoundService.instance.play(UiSound.tap);
                          onModeChanged!(0);
                        }
                      },
                    ),
                  ),
                  Expanded(
                    child: _HeroTabPill(
                      label: 'Kayıt Ol',
                      icon: Icons.person_add_alt_1_rounded,
                      isSelected: authMode == 1,
                      onTap: () {
                        if (authMode != 1) {
                          HapticFeedback.selectionClick();
                          AppSoundService.instance.play(UiSound.tap);
                          onModeChanged!(1);
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _HeroTabPill extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _HeroTabPill({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        height: 40,
        decoration: BoxDecoration(
          color: isSelected ? context.heroAccentBg : Colors.transparent,
          borderRadius: BorderRadius.circular(50),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected ? context.heroAccentFg : context.heroMuted,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: isSelected ? context.heroAccentFg : context.heroMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── 2. Üst Sekmeler (Bağımsız kullanım uyumluluğu) ───────────────────────────

class LoginModeSwitcher extends StatelessWidget {
  final int authMode;
  final ValueChanged<int> onModeChanged;

  const LoginModeSwitcher({
    super.key,
    required this.authMode,
    required this.onModeChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: context.surfaceLowColor,
        borderRadius: BorderRadius.circular(50),
        border: Border.all(color: context.cardBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: _TabPill(
              label: 'Giriş Yap',
              icon: Icons.login_rounded,
              isSelected: authMode == 0,
              onTap: () {
                HapticFeedback.selectionClick();
                AppSoundService.instance.play(UiSound.tap);
                onModeChanged(0);
              },
            ),
          ),
          Flexible(
            child: _TabPill(
              label: 'Kayıt Ol',
              icon: Icons.person_add_alt_1_rounded,
              isSelected: authMode == 1,
              onTap: () {
                HapticFeedback.selectionClick();
                AppSoundService.instance.play(UiSound.tap);
                onModeChanged(1);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _TabPill({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? context.primaryButtonBg : Colors.transparent,
          borderRadius: BorderRadius.circular(50),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 15,
              color: isSelected ? context.primaryButtonFg : context.textMuted,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color:
                      isSelected ? context.primaryButtonFg : context.textMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── 3. Google ile Devam Et Butonu ────────────────────────────────────────────

class LoginGoogleButton extends StatelessWidget {
  final int authMode;
  final bool isLoading;
  final VoidCallback onTap;

  const LoginGoogleButton({
    super.key,
    required this.authMode,
    required this.isLoading,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          backgroundColor: context.cardColor,
          foregroundColor: context.textPrimary,
          side: BorderSide(color: context.cardBorder),
          shape: const StadiumBorder(),
          elevation: 0,
        ),
        onPressed: isLoading
            ? null
            : () {
                AppSoundService.instance.play(UiSound.tap);
                onTap();
              },
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
                border: Border.all(color: context.cardBorder),
              ),
              child: const Center(
                child: Text(
                  'G',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF4285F4),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                authMode == 0
                    ? 'Google ile Devam Et'
                    : 'Google ile Hızlı Kaydol',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: context.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
