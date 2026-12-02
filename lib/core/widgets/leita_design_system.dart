import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../theme/theme_colors.dart';
import '../../widgets/app_profile_avatar_button.dart';

/// Tüm ana sekmeler ve detay ekranları için birleşik tasarım sabitleri.
class LeitaDesignTokens {
  const LeitaDesignTokens._();

  static const double toolbarHeight = 58.0;
  static const double horizontalPadding = 20.0;
  static const double sectionGap = 16.0;
  static const double cardRadius = 16.0;
  static const double heroRadius = 18.0;
  static const EdgeInsets heroPadding = EdgeInsets.all(20);
  static const EdgeInsets pageScrollPadding = EdgeInsets.fromLTRB(20, 12, 20, 32);
}

/// Tüm üst sekmelerde (Cüzdan, Abonelik, Analiz, Ayarlar) standart yükseklik,
/// tipografi ve senkronize profil avatarı sunan birleşik AppBar.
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
      backgroundColor: context.cardColor.withValues(alpha: 0.94),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 1,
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
                    letterSpacing: -0.3,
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
                letterSpacing: -0.3,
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
      bottom: bottom ??
          PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(
              height: 1,
              color: context.isDark
                  ? context.borderSubtle.withValues(alpha: 0.5)
                  : AppColors.surfaceVariant.withValues(alpha: 0.7),
            ),
          ),
    );
  }
}

/// Ana sayfa, Cüzdan, Abonelik ve Analiz için tutarlı Hero Kart kabuğu.
class LeitaHeroCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const LeitaHeroCard({
    super.key,
    required this.child,
    this.padding = LeitaDesignTokens.heroPadding,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(LeitaDesignTokens.heroRadius),
        border: Border.all(
          color: context.isDark
              ? context.borderSubtle
              : AppColors.surfaceVariant,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}
