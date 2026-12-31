import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../constants/app_colors.dart';
import '../theme/theme_colors.dart';
import '../utils/sound_service.dart';
import '../../widgets/app_profile_avatar_button.dart';

/// Tüm ana sekmeler ve detay ekranları için birleşik v3.0 tasarım sabitleri.
class LeitaDesignTokens {
  const LeitaDesignTokens._();

  static const double toolbarHeight = 58.0;
  static const double horizontalPadding = 16.0;
  static const double sectionGap = 16.0;
  static const double cardRadius = 20.0;
  static const double heroRadius = 24.0;
  static const double navRadius = 28.0;
  static const EdgeInsets heroPadding = EdgeInsets.all(20);
  static const EdgeInsets pageScrollPadding = EdgeInsets.fromLTRB(16, 10, 16, 28);
}

/// Tüm üst sekmelerde (Cüzdan, Abonelik, Analiz, Ayarlar) standart yükseklik,
/// sade kanvas uyumu ve senkronize profil avatarı sunan birleşik AppBar.
class LeitaPageAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final String? subtitle;
  final Widget? leading;
  final List<Widget>? extraActions;
  final bool showProfileAvatar;
  final VoidCallback? onProfileTap;
  final PreferredSizeWidget? bottom;

  const LeitaPageAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.extraActions,
    this.showProfileAvatar = true,
    this.onProfileTap,
    this.bottom,
  });

  @override
  Size get preferredSize => Size.fromHeight(
        LeitaDesignTokens.toolbarHeight +
            (bottom?.preferredSize.height ?? 0.0),
      );

  @override
  Widget build(BuildContext context) {
    return AppBar(
      toolbarHeight: LeitaDesignTokens.toolbarHeight,
      backgroundColor: context.bgColor,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0.5,
      shadowColor: context.borderSubtle.withValues(alpha: 0.25),
      leading: leading,
      automaticallyImplyLeading: leading == null,
      centerTitle: false,
      titleSpacing: leading == null ? LeitaDesignTokens.horizontalPadding : 4,
      title: subtitle != null && subtitle!.isNotEmpty
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                    color: context.textPrimary,
                  ),
                ),
                Text(
                  subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    color: context.textMuted,
                  ),
                ),
              ],
            )
          : Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 20,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.4,
                color: context.textPrimary,
              ),
            ),
      actions: [
        ...?extraActions,
        if (showProfileAvatar)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: AppProfileAvatarButton(onTap: onProfileTap),
          )
        else
          const SizedBox(width: 8),
      ],
      bottom: bottom,
    );
  }
}

/// Ana sayfa, Cüzdan, Abonelik ve Analiz için tutarlı Hero Kart kabuğu.
/// `darkHero: true` verildiğinde VELTO/Wise çizgisinde derin orman yeşili gradient uygular.
class LeitaHeroCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool darkHero;

  const LeitaHeroCard({
    super.key,
    required this.child,
    this.padding = LeitaDesignTokens.heroPadding,
    this.darkHero = false,
  });

  @override
  Widget build(BuildContext context) {
    if (darkHero) {
      return Container(
        padding: padding,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [context.heroBg, context.heroBgEnd],
          ),
          borderRadius: BorderRadius.circular(LeitaDesignTokens.heroRadius),
          border: Border.all(
            color: Colors.white.withValues(alpha: context.isDark ? 0.08 : 0.10),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: context.isDark ? 0.32 : 0.16),
              blurRadius: 22,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: child,
      );
    }

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(LeitaDesignTokens.cardRadius),
        border: Border.all(color: context.cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: context.isDark ? 0.16 : 0.03),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Revolut + VELTO çizgisinde kenarlardan ayrık yüzen kapsül alt navigasyon.
/// İçeride standart Material `NavigationBar` kullanarak erişilebilirlik ve test uyumluluğunu korur.
class LeitaFloatingNavBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final List<NavigationDestination> destinations;

  const LeitaFloatingNavBar({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.destinations,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor =
        context.isDark ? const Color(0xFF151B18) : AppColors.heroForestDark;
    final borderColor = Colors.white.withValues(alpha: 0.10);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(LeitaDesignTokens.navRadius),
            border: Border.all(color: borderColor),
            boxShadow: [
              BoxShadow(
                color:
                    Colors.black.withValues(alpha: context.isDark ? 0.42 : 0.22),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(LeitaDesignTokens.navRadius),
            child: NavigationBar(
              selectedIndex: selectedIndex,
              onDestinationSelected: (i) {
                HapticFeedback.selectionClick();
                if (i != selectedIndex) {
                  AppSoundService.instance.play(UiSound.tab);
                }
                onDestinationSelected(i);
              },
              destinations: destinations,
            ),
          ),
        ),
      ),
    );
  }
}

/// Türkçe para tutarını tam sayı vurgulu ve küçük/yumuşak kuruşlu (`,00 ₺`) gösterir.
/// `Text.rich` kullandığı için `find.text('10.000,00 ₺')` testleriyle birebir uyumludur.
class LeitaFormattedAmountText extends StatelessWidget {
  final String formattedAmount;
  final double mainFontSize;
  final double minorFontSize;
  final Color color;
  final FontWeight mainWeight;
  final double minorOpacity;

  const LeitaFormattedAmountText({
    super.key,
    required this.formattedAmount,
    this.mainFontSize = 34,
    this.minorFontSize = 20,
    required this.color,
    this.mainWeight = FontWeight.w800,
    this.minorOpacity = 0.68,
  });

  @override
  Widget build(BuildContext context) {
    final commaIdx = formattedAmount.indexOf(',');
    if (commaIdx == -1) {
      return Text(
        formattedAmount,
        maxLines: 1,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: mainFontSize,
          fontWeight: mainWeight,
          letterSpacing: -0.9,
          color: color,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      );
    }

    final intPart = formattedAmount.substring(0, commaIdx);
    final minorPart = formattedAmount.substring(commaIdx);
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: intPart,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: mainFontSize,
              fontWeight: mainWeight,
              letterSpacing: -0.9,
              color: color,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          TextSpan(
            text: minorPart,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: minorFontSize,
              fontWeight: FontWeight.w500,
              letterSpacing: -0.3,
              color: color.withValues(alpha: minorOpacity),
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
      maxLines: 1,
    );
  }
}

/// Revolut tarzı kenarlardan ayrık (inset), yüksek yarıçaplı onay bottom sheet'i.
Future<bool> showLeitaInsetConfirmSheet({
  required BuildContext context,
  required String title,
  required String message,
  String confirmLabel = 'Onayla',
  String cancelLabel = 'İptal',
  IconData icon = Icons.info_outline_rounded,
  bool isDestructive = false,
}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) {
      final accent = isDestructive ? ctx.accentRed : ctx.accentGreen;
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            decoration: BoxDecoration(
              color: ctx.cardColor,
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: ctx.cardBorder),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.22),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: ctx.borderSubtle,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(icon, color: accent, size: 24),
                ),
                const SizedBox(height: 12),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: ctx.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: ctx.textMuted,
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: TextButton(
                          style: TextButton.styleFrom(
                            backgroundColor: ctx.surfaceLowColor,
                            foregroundColor: ctx.textPrimary,
                            shape: const StadiumBorder(),
                          ),
                          onPressed: () => Navigator.of(ctx).pop(false),
                          child: Text(
                            cancelLabel,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor:
                                isDestructive ? ctx.accentRed : ctx.heroBg,
                            foregroundColor: Colors.white,
                            shape: const StadiumBorder(),
                          ),
                          onPressed: () => Navigator.of(ctx).pop(true),
                          child: Text(
                            confirmLabel,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
  return result ?? false;
}
