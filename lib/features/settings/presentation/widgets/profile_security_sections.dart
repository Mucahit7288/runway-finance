import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/theme_colors.dart';

/// Aktif cihaz oturumu modeli.
class ActiveDevice {
  final String name;
  final String location;
  final String statusText;
  final bool isCurrentDevice;
  final IconData icon;

  const ActiveDevice({
    required this.name,
    required this.location,
    required this.statusText,
    required this.isCurrentDevice,
    required this.icon,
  });
}

/// Profil avatar ve kimlik doğrulama banner'ı.
class ProfileIdentityBanner extends StatelessWidget {
  final String displayName;
  final String username;
  final bool hasImage;
  final String? imagePath;
  final VoidCallback onChangePhoto;

  const ProfileIdentityBanner({
    super.key,
    required this.displayName,
    required this.username,
    required this.hasImage,
    required this.imagePath,
    required this.onChangePhoto,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Center(
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: context.surfaceMidColor,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: hasImage && imagePath != null
                    ? ClipOval(
                        child: Image.file(
                          File(imagePath!),
                          width: 88,
                          height: 88,
                          fit: BoxFit.cover,
                        ),
                      )
                    : Center(
                        child: Text(
                          displayName.isNotEmpty
                              ? displayName.substring(0, 1).toUpperCase()
                              : 'U',
                          style: TextStyle(
                            fontSize: 36,
                            fontWeight: FontWeight.bold,
                            color: context.textPrimary,
                          ),
                        ),
                      ),
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: GestureDetector(
                  onTap: onChangePhoto,
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: context.primaryButtonBg,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.2),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.photo_camera,
                      size: 15,
                      color: context.primaryButtonFg,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: context.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: context.isDark
                    ? context.accentGreen.withValues(alpha: 0.16)
                    : AppColors.secondaryContainer,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.check_circle,
                    size: 12,
                    color: context.accentGreen,
                  ),
                  const SizedBox(width: 3),
                  Text(
                    'Doğrulandı',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: context.accentGreen,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          '@${username.isNotEmpty ? username : "kullanici"} • Aktif Üye',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12,
            color: context.textMuted,
          ),
        ),
      ],
    );
  }
}

/// Profil / Güvenlik sekmeli seçici.
class ProfileSegmentedTabSelector extends StatelessWidget {
  final int selectedTab;
  final ValueChanged<int> onTabChanged;

  const ProfileSegmentedTabSelector({
    super.key,
    required this.selectedTab,
    required this.onTabChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: context.surfaceMidColor,
        borderRadius: BorderRadius.circular(50),
      ),
      child: Row(
        children: [
          Expanded(
            child: _TabButton(
              icon: Icons.person_outline,
              label: 'Profil Bilgileri',
              isSelected: selectedTab == 0,
              onTap: () {
                HapticFeedback.selectionClick();
                onTabChanged(0);
              },
            ),
          ),
          Expanded(
            child: _TabButton(
              icon: Icons.shield_outlined,
              label: 'Giriş & Güvenlik',
              isSelected: selectedTab == 1,
              onTap: () {
                HapticFeedback.selectionClick();
                onTabChanged(1);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _TabButton({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? context.cardColor : Colors.transparent,
          borderRadius: BorderRadius.circular(40),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 15,
              color: isSelected ? context.textPrimary : context.textMuted,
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
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? context.textPrimary : context.textMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kişisel bilgiler formu sekmesi.
class ProfilePersonalInfoSection extends StatelessWidget {
  final TextEditingController nameController;
  final TextEditingController usernameController;
  final TextEditingController bioController;
  final String email;
  final String phoneNumber;
  final String selectedCurrency;
  final String currencySymbol;
  final VoidCallback onFieldChanged;
  final VoidCallback onEditEmail;
  final VoidCallback onEditPhone;
  final VoidCallback onSelectCurrency;

  const ProfilePersonalInfoSection({
    super.key,
    required this.nameController,
    required this.usernameController,
    required this.bioController,
    required this.email,
    required this.phoneNumber,
    required this.selectedCurrency,
    required this.currencySymbol,
    required this.onFieldChanged,
    required this.onEditEmail,
    required this.onEditPhone,
    required this.onSelectCurrency,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: context.isDark ? 0.2 : 0.02),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _FieldLabel('AD & SOYAD'),
          const SizedBox(height: 6),
          TextField(
            controller: nameController,
            onChanged: (_) => onFieldChanged(),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: context.textPrimary,
            ),
            decoration: _inputDecoration(context, Icons.badge_outlined),
          ),
          const SizedBox(height: 14),
          const _FieldLabel('KULLANICI ADI'),
          const SizedBox(height: 6),
          TextField(
            controller: usernameController,
            onChanged: (_) => onFieldChanged(),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: context.textPrimary,
            ),
            decoration:
                _inputDecoration(context, Icons.alternate_email, iconSize: 18),
          ),
          const SizedBox(height: 14),
          const _FieldLabel('E-POSTA ADRESİ'),
          const SizedBox(height: 6),
          _ActionValueTile(
            icon: Icons.mail_outline,
            iconSize: 20,
            value: email,
            buttonLabel: 'Değiştir',
            onTap: onEditEmail,
          ),
          const SizedBox(height: 14),
          const _FieldLabel('TELEFON NUMARASI'),
          const SizedBox(height: 6),
          _ActionValueTile(
            icon: Icons.call_outlined,
            iconSize: 19,
            value: phoneNumber,
            valueBold: true,
            buttonLabel: 'Güncelle',
            onTap: onEditPhone,
          ),
          const SizedBox(height: 14),
          const _FieldLabel('BİYOGRAFİ / FİNANSAL NOT'),
          const SizedBox(height: 6),
          TextField(
            controller: bioController,
            maxLines: 2,
            style: TextStyle(fontSize: 13, color: context.textPrimary),
            decoration: InputDecoration(
              filled: true,
              fillColor: context.surfaceLowColor,
              hintText:
                  'Kendiniz veya finansal hedefleriniz hakkında kısa not...',
              hintStyle: TextStyle(color: context.textMuted),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.all(12),
            ),
          ),
          const SizedBox(height: 14),
          const _FieldLabel('VARSAYILAN PARA BİRİMİ'),
          const SizedBox(height: 6),
          Material(
            color: context.surfaceLowColor,
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              onTap: onSelectCurrency,
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: context.surfaceMidColor,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        currencySymbol,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: context.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        selectedCurrency,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: context.textPrimary,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.expand_more,
                      size: 20,
                      color: context.textMuted,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(BuildContext context, IconData icon,
      {double iconSize = 20}) {
    return InputDecoration(
      filled: true,
      fillColor: context.surfaceLowColor,
      prefixIcon: Icon(icon, size: iconSize, color: context.textMuted),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide.none,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.6,
        color: context.textMuted,
      ),
    );
  }
}

class _ActionValueTile extends StatelessWidget {
  final IconData icon;
  final double iconSize;
  final String value;
  final bool valueBold;
  final String buttonLabel;
  final VoidCallback onTap;

  const _ActionValueTile({
    required this.icon,
    required this.iconSize,
    required this.value,
    this.valueBold = false,
    required this.buttonLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.surfaceLowColor,
        borderRadius: BorderRadius.circular(10),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          Icon(icon, size: iconSize, color: context.textMuted),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: valueBold ? FontWeight.w600 : FontWeight.w500,
                color: context.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: context.surfaceMidColor,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                buttonLabel,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: context.textPrimary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Giriş & Güvenlik sekmesi.
class ProfileSecuritySection extends StatelessWidget {
  final bool biometricEnabled;
  final bool twoFactorEnabled;
  final bool loginAlertsEnabled;
  final VoidCallback onChangePassword;
  final VoidCallback onChangePin;
  final ValueChanged<bool> onBiometricChanged;
  final VoidCallback onTwoFactorTap;
  final ValueChanged<bool> onLoginAlertsChanged;

  const ProfileSecuritySection({
    super.key,
    required this.biometricEnabled,
    required this.twoFactorEnabled,
    required this.loginAlertsEnabled,
    required this.onChangePassword,
    required this.onChangePin,
    required this.onBiometricChanged,
    required this.onTwoFactorTap,
    required this.onLoginAlertsChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Güvenlik Düzeyi Kartı
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.cardColor,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color:
                    Colors.black.withValues(alpha: context.isDark ? 0.2 : 0.02),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: context.isDark
                          ? context.accentGreen.withValues(alpha: 0.16)
                          : AppColors.secondaryContainer,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.security,
                      size: 18,
                      color: context.accentGreen,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: RichText(
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      text: TextSpan(
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: context.textPrimary,
                        ),
                        children: [
                          const TextSpan(text: 'Hesap Güvenlik Seviyesi: '),
                          TextSpan(
                            text: '%95 (Yüksek)',
                            style: TextStyle(
                              color: context.accentGreen,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: 0.95,
                  minHeight: 6,
                  backgroundColor: context.surfaceMidColor,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    context.accentGreen,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Biyometrik kilit, 6 haneli PIN ve 2FA koruması etkin.',
                style: TextStyle(
                  fontSize: 11,
                  color: context.textMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Giriş Seçenekleri & Parola Kartı
        Container(
          decoration: BoxDecoration(
            color: context.cardColor,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color:
                    Colors.black.withValues(alpha: context.isDark ? 0.2 : 0.02),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            children: [
              _SecurityButtonRow(
                icon: Icons.lock_outline,
                title: 'Giriş Şifresi (Parola)',
                subtitle: '••••••••••••',
                letterSpacing: 1.5,
                buttonLabel: 'Şifre Değiştir',
                onTap: onChangePassword,
              ),
              Divider(
                height: 1,
                indent: 64,
                color: context.borderSubtle,
              ),
              _SecurityButtonRow(
                icon: Icons.pin,
                title: '6 Haneli Uygulama PIN',
                subtitle: '••••••',
                letterSpacing: 2.0,
                buttonLabel: 'PIN Değiştir',
                onTap: onChangePin,
              ),
              Divider(
                height: 1,
                indent: 64,
                color: context.borderSubtle,
              ),
              _SecuritySwitchRow(
                icon: Icons.fingerprint,
                title: 'Biyometrik Giriş (Face ID / Dokunmatik)',
                subtitle: 'Uygulama açılışında biyometrik sor',
                value: biometricEnabled,
                onChanged: onBiometricChanged,
              ),
              Divider(
                height: 1,
                indent: 64,
                color: context.borderSubtle,
              ),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onTwoFactorTap,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: context.surfaceLowColor,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.phonelink_lock,
                            size: 20,
                            color: context.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      'İki Adımlı Doğrulama (2FA)',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: context.textPrimary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: twoFactorEnabled
                                          ? (context.isDark
                                              ? context.accentGreen
                                                  .withValues(alpha: 0.16)
                                              : AppColors.secondaryContainer)
                                          : context.surfaceMidColor,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      twoFactorEnabled ? 'Aktif' : 'Pasif',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: twoFactorEnabled
                                            ? context.accentGreen
                                            : context.textMuted,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Google Authenticator ile güvenli giriş',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: context.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right,
                          size: 20,
                          color: context.textMuted,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Divider(
                height: 1,
                indent: 64,
                color: context.borderSubtle,
              ),
              _SecuritySwitchRow(
                icon: Icons.notifications_active_outlined,
                title: 'Giriş Güvenlik Uyarıları',
                subtitle:
                    'Yeni cihazdan giriş olduğunda e-posta ve anlık bildirim gönder',
                value: loginAlertsEnabled,
                onChanged: onLoginAlertsChanged,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SecurityButtonRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final double letterSpacing;
  final String buttonLabel;
  final VoidCallback onTap;

  const _SecurityButtonRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.letterSpacing,
    required this.buttonLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: context.surfaceLowColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 20, color: context.textPrimary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: context.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    letterSpacing: letterSpacing,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: context.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: context.surfaceMidColor,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                buttonLabel,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: context.textPrimary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SecuritySwitchRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SecuritySwitchRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: context.surfaceLowColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 20, color: context.textPrimary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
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
                    fontSize: 11,
                    color: context.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            activeTrackColor: context.accentGreen,
            onChanged: (v) {
              HapticFeedback.lightImpact();
              onChanged(v);
            },
          ),
        ],
      ),
    );
  }
}

/// Aktif oturumlar ve cihazlar bölümü.
class ProfileActiveSessionsSection extends StatelessWidget {
  final List<ActiveDevice> devices;
  final VoidCallback onSignOutAllOtherDevices;

  const ProfileActiveSessionsSection({
    super.key,
    required this.devices,
    required this.onSignOutAllOtherDevices,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Row(
                children: [
                  Icon(
                    Icons.devices,
                    size: 16,
                    color: context.textMuted,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'AKTİF OTURUMLAR VE CİHAZLAR',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                        color: context.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${devices.length} Cihaz',
              style: TextStyle(
                fontSize: 11,
                color: context.textMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: context.cardColor,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color:
                    Colors.black.withValues(alpha: context.isDark ? 0.2 : 0.02),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            children: [
              ...devices.asMap().entries.map((entry) {
                final i = entry.key;
                final dev = entry.value;
                final isLast = i == devices.length - 1;

                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: context.surfaceLowColor,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              dev.icon,
                              size: 20,
                              color: context.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        dev.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: context.textPrimary,
                                        ),
                                      ),
                                    ),
                                    if (dev.isCurrentDevice) ...[
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 1,
                                        ),
                                        decoration: BoxDecoration(
                                          color: context.surfaceMidColor,
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          'Bu Cihaz',
                                          style: TextStyle(
                                            fontSize: 9,
                                            fontWeight: FontWeight.w600,
                                            color: context.textPrimary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        dev.location,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: context.textMuted,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      ' • ',
                                      style: TextStyle(
                                        color: context.textMuted,
                                      ),
                                    ),
                                    if (dev.isCurrentDevice) ...[
                                      Container(
                                        width: 6,
                                        height: 6,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: context.accentGreen,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        dev.statusText,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: context.accentGreen,
                                        ),
                                      ),
                                    ] else
                                      Text(
                                        dev.statusText,
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: context.textMuted,
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          if (!dev.isCurrentDevice)
                            IconButton(
                              icon: Icon(
                                Icons.logout,
                                size: 18,
                                color: context.textMuted,
                              ),
                              onPressed: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      '${dev.name} oturumu kapatıldı.',
                                    ),
                                  ),
                                );
                              },
                              tooltip: 'Oturumu Sonlandır',
                            ),
                        ],
                      ),
                    ),
                    if (!isLast)
                      Divider(
                        height: 1,
                        indent: 64,
                        color: context.borderSubtle,
                      ),
                  ],
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Center(
          child: TextButton.icon(
            style: TextButton.styleFrom(
              foregroundColor: context.accentRed,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            ),
            onPressed: onSignOutAllOtherDevices,
            icon: const Icon(Icons.no_accounts, size: 16),
            label: const Text(
              'Tüm Diğer Oturumlardan Çıkış Yap',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );
  }
}

/// Profil ekranı alt kaydet ve çıkış yap butonları.
class ProfileBottomActions extends StatelessWidget {
  final VoidCallback onSave;
  final VoidCallback onLogout;

  const ProfileBottomActions({
    super.key,
    required this.onSave,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Material(
          color: context.primaryButtonBg,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: onSave,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
              alignment: Alignment.center,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.save_outlined,
                      size: 18, color: context.primaryButtonFg),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Değişiklikleri Kaydet',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: context.primaryButtonFg,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextButton.icon(
          style: TextButton.styleFrom(
            foregroundColor: context.textMuted,
          ),
          onPressed: onLogout,
          icon: const Icon(Icons.logout, size: 16),
          label: const Text(
            'Oturumu Kapat ve Giriş Ekranına Git',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
          ),
        ),
      ],
    );
  }
}
