import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/providers/settings_provider.dart';
import '../../../../core/theme/theme_colors.dart';
import '../../../../core/utils/calculation_utils.dart';
import '../../../../services/biometric_service.dart';
import '../../../auth/providers/security_lock_provider.dart';
import '../../../dashboard/providers/capital_provider.dart';

class _SheetDragHandle extends StatelessWidget {
  const _SheetDragHandle();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 36,
        height: 4,
        decoration: BoxDecoration(
          color: context.borderSubtle,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}

/// Para birimi seçim bottom sheet'i.
class SettingsCurrencySheet extends StatelessWidget {
  final String currentCode;
  final void Function(String code, String symbol) onSelected;

  const SettingsCurrencySheet({
    super.key,
    required this.currentCode,
    required this.onSelected,
  });

  static const List<Map<String, String>> _currencies = [
    {'code': 'TRY', 'symbol': '₺', 'name': 'Türk Lirası'},
    {'code': 'USD', 'symbol': '\$', 'name': 'Amerikan Doları'},
    {'code': 'EUR', 'symbol': '€', 'name': 'Euro'},
    {'code': 'GBP', 'symbol': '£', 'name': 'İngiliz Sterlini'},
    {'code': 'JPY', 'symbol': '¥', 'name': 'Japon Yeni'},
    {'code': 'CHF', 'symbol': 'Fr.', 'name': 'İsviçre Frangı'},
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const _SheetDragHandle(),
            const SizedBox(height: 16),
            Text(
              'Para Birimi Seç',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: context.textPrimary,
              ),
            ),
            const SizedBox(height: 16),
            ..._currencies.map((c) {
              final isSelected = c['code'] == currentCode;
              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: context.surfaceMidColor,
                  ),
                  child: Center(
                    child: Text(
                      c['symbol']!,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: context.textPrimary,
                      ),
                    ),
                  ),
                ),
                title: Text(
                  c['name']!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: context.textPrimary,
                  ),
                ),
                subtitle: Text(
                  c['code']!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    color: context.textMuted,
                  ),
                ),
                trailing: isSelected
                    ? Icon(
                        Icons.check_circle,
                        color: context.accentGreen,
                        size: 22,
                      )
                    : null,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onSelected(c['code']!, c['symbol']!);
                  Navigator.pop(context);
                },
              );
            }),
          ],
        ),
      ),
    );
  }
}

/// Uygulama dili seçim bottom sheet'i.
class SettingsLanguageSheet extends StatelessWidget {
  final String currentLanguage;
  final ValueChanged<String> onSelected;

  const SettingsLanguageSheet({
    super.key,
    required this.currentLanguage,
    required this.onSelected,
  });

  static const List<Map<String, String>> _languages = [
    {'name': 'Türkçe', 'locale': 'tr_TR', 'flag': '🇹🇷'},
    {'name': 'English', 'locale': 'en_US', 'flag': '🇺🇸'},
    {'name': 'Deutsch', 'locale': 'de_DE', 'flag': '🇩🇪'},
    {'name': 'Français', 'locale': 'fr_FR', 'flag': '🇫🇷'},
    {'name': 'Español', 'locale': 'es_ES', 'flag': '🇪🇸'},
    {'name': 'العربية', 'locale': 'ar_SA', 'flag': '🇸🇦'},
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const _SheetDragHandle(),
            const SizedBox(height: 16),
            Text(
              'Uygulama Dilini Seçin',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: context.textPrimary,
              ),
            ),
            const SizedBox(height: 16),
            ..._languages.map((l) {
              final isSelected = l['name'] == currentLanguage;
              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: context.surfaceLowColor,
                  ),
                  child: Center(
                    child: Text(
                      l['flag']!,
                      style: const TextStyle(fontSize: 22),
                    ),
                  ),
                ),
                title: Text(
                  l['name']!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: context.textPrimary,
                  ),
                ),
                subtitle: Text(
                  l['locale']!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: context.textMuted,
                  ),
                ),
                trailing: isSelected
                    ? Icon(
                        Icons.check_circle,
                        color: context.accentGreen,
                        size: 22,
                      )
                    : null,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onSelected(l['name']!);
                  Navigator.pop(context);
                },
              );
            }),
          ],
        ),
      ),
    );
  }
}

/// 4 haneli güvenlik PIN belirleme / değiştirme / kaldırma sheet'i.
class SettingsPinChangeSheet extends ConsumerStatefulWidget {
  const SettingsPinChangeSheet({super.key});

  @override
  ConsumerState<SettingsPinChangeSheet> createState() =>
      _SettingsPinChangeSheetState();
}

class _SettingsPinChangeSheetState
    extends ConsumerState<SettingsPinChangeSheet> {
  int _step = 1; // 0: Eski PIN, 1: Yeni PIN, 2: Tekrar PIN
  String _pin = '';
  String _newPin = '';
  String? _error;
  bool _hasExistingPin = false;

  @override
  void initState() {
    super.initState();
    final hasPin = ref.read(securityLockProvider).hasPin;
    _hasExistingPin = hasPin;
    _step = hasPin ? 0 : 1;
  }

  void _onDigit(String d) {
    if (_pin.length >= 4) return;
    HapticFeedback.lightImpact();
    setState(() {
      _pin += d;
      _error = null;
    });

    if (_pin.length == 4) {
      _handleStepComplete();
    }
  }

  void _onDelete() {
    if (_pin.isEmpty) return;
    HapticFeedback.lightImpact();
    setState(() {
      _pin = _pin.substring(0, _pin.length - 1);
      _error = null;
    });
  }

  Future<void> _handleStepComplete() async {
    await Future.delayed(const Duration(milliseconds: 160));
    if (!mounted) return;

    if (_step == 0) {
      final ok = await BiometricService.instance.verifyPin(_pin);
      if (!mounted) return;
      if (ok) {
        setState(() {
          _step = 1;
          _pin = '';
        });
      } else {
        HapticFeedback.heavyImpact();
        setState(() {
          _error = 'Mevcut PIN kodu hatalı.';
          _pin = '';
        });
      }
    } else if (_step == 1) {
      setState(() {
        _newPin = _pin;
        _step = 2;
        _pin = '';
      });
    } else if (_step == 2) {
      if (_pin == _newPin) {
        final navigator = Navigator.of(context);
        final messenger = ScaffoldMessenger.maybeOf(context);
        await ref.read(securityLockProvider.notifier).savePin(_newPin);
        if (!mounted) return;
        HapticFeedback.mediumImpact();
        navigator.pop();
        messenger?.showSnackBar(
          const SnackBar(
            content: Text('4 haneli güvenlik PIN kodunuz kaydedildi!'),
            backgroundColor: AppColors.secondary,
          ),
        );
      } else {
        HapticFeedback.heavyImpact();
        setState(() {
          _error = 'Girdiğiniz PIN kodları eşleşmiyor.';
          _pin = '';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = _step == 0
        ? 'Mevcut PIN Kodu'
        : _step == 1
            ? 'Yeni PIN Kodu'
            : 'Yeni PIN Kodunu Doğrula';
    final subtitle = _step == 0
        ? 'Devam etmek için mevcut 4 haneli PIN kodunuzu girin.'
        : _step == 1
            ? '4 haneli yeni güvenlik PIN kodunuzu belirleyin.'
            : 'Lütfen yeni PIN kodunuzu tekrar girin.';

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const _SheetDragHandle(),
            const SizedBox(height: 16),
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: context.surfaceLowColor,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.lock_outline,
                size: 26,
                color: context.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: context.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                color: context.textMuted,
              ),
            ),
            const SizedBox(height: 24),

            // PIN Noktaları (4 dots)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(4, (i) {
                final filled = i < _pin.length;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  margin: const EdgeInsets.symmetric(horizontal: 10),
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: filled
                        ? context.textPrimary
                        : (context.isDark
                            ? context.surfaceMidColor
                            : AppColors.surfaceContainerHigh),
                    border: Border.all(
                      color: filled
                          ? context.textPrimary
                          : context.borderSubtle,
                      width: 1.5,
                    ),
                  ),
                );
              }),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: context.accentRed,
                ),
              ),
            ],
            const SizedBox(height: 24),

            // Sanal Numpad
            _buildNumpad(),
            if (_hasExistingPin) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: () async {
                  final navigator = Navigator.of(context);
                  final messenger = ScaffoldMessenger.maybeOf(context);
                  await ref.read(securityLockProvider.notifier).disablePin();
                  if (!mounted) return;
                  navigator.pop();
                  messenger?.showSnackBar(
                    const SnackBar(
                      content: Text('PIN kilidi kaldırıldı.'),
                    ),
                  );
                },
                child: Text(
                  'PIN Kilidini Kaldır',
                  style: TextStyle(color: context.accentRed),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildNumpad() {
    return Column(
      children: [
        for (int row = 0; row < 3; row++)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (int col = 1; col <= 3; col++)
                  _numpadBtn('${row * 3 + col}'),
              ],
            ),
          ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            const SizedBox(width: 64, height: 64),
            _numpadBtn('0'),
            Semantics(
              button: true,
              label: 'Sil',
              child: InkWell(
                onTap: _onDelete,
                customBorder: const CircleBorder(),
                child: SizedBox(
                  width: 64,
                  height: 64,
                  child: Center(
                    child: Icon(
                      Icons.backspace_outlined,
                      size: 22,
                      color: context.textPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _numpadBtn(String digit) {
    return Material(
      color: context.surfaceLowColor,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: () => _onDigit(digit),
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 64,
          height: 64,
          child: Center(
            child: Text(
              digit,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w600,
                color: context.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Günlük ve aylık harcama limitleri bottom sheet'i.
class SettingsSpendingLimitsSheet extends StatefulWidget {
  final double currentDaily;
  final double currentMonthly;
  final void Function(double daily, double monthly) onSave;

  const SettingsSpendingLimitsSheet({
    super.key,
    required this.currentDaily,
    required this.currentMonthly,
    required this.onSave,
  });

  @override
  State<SettingsSpendingLimitsSheet> createState() =>
      _SettingsSpendingLimitsSheetState();
}

class _SettingsSpendingLimitsSheetState
    extends State<SettingsSpendingLimitsSheet> {
  late final TextEditingController _dailyCtrl;
  late final TextEditingController _monthlyCtrl;

  @override
  void initState() {
    super.initState();
    _dailyCtrl =
        TextEditingController(text: widget.currentDaily.toStringAsFixed(0));
    _monthlyCtrl =
        TextEditingController(text: widget.currentMonthly.toStringAsFixed(0));
  }

  @override
  void dispose() {
    _dailyCtrl.dispose();
    _monthlyCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.only(
          left: 24,
          right: 24,
          top: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _SheetDragHandle(),
            const SizedBox(height: 16),
            Text(
              'Harcama Limitlerini Belirle',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: context.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Günlük ve aylık bütçenizi aşmamak için akıllı uyarı limitleri tanımlayın.',
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: context.textMuted,
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _dailyCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Günlük Harcama Limiti (₺)',
                hintText: '1000',
                prefixIcon: const Icon(Icons.today_outlined),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _monthlyCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Aylık Harcama Limiti (₺)',
                hintText: '25000',
                prefixIcon: const Icon(Icons.calendar_month_outlined),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: context.primaryButtonBg,
                  foregroundColor: context.primaryButtonFg,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () {
                  final daily =
                      double.tryParse(_dailyCtrl.text.replaceAll(',', '.')) ??
                          widget.currentDaily;
                  final monthly = double.tryParse(
                          _monthlyCtrl.text.replaceAll(',', '.')) ??
                      widget.currentMonthly;
                  widget.onSave(daily, monthly);
                  Navigator.pop(context);
                },
                child: const Text(
                  'Limitleri Kaydet',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tema seçim bottom sheet'i.
class SettingsThemeSheet extends ConsumerWidget {
  const SettingsThemeSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentTheme = ref.watch(settingsProvider).themeMode;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const _SheetDragHandle(),
            const SizedBox(height: 16),
            Text(
              'Tema Seç',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: context.textPrimary,
              ),
            ),
            const SizedBox(height: 16),
            _ThemeOption(
              label: 'Açık / Minimalist',
              icon: Icons.light_mode_outlined,
              isSelected: currentTheme == ThemeMode.light,
              onTap: () {
                ref.read(settingsProvider.notifier).setThemeMode(ThemeMode.light);
                Navigator.pop(context);
              },
            ),
            _ThemeOption(
              label: 'Koyu',
              icon: Icons.dark_mode_outlined,
              isSelected: currentTheme == ThemeMode.dark,
              onTap: () {
                ref.read(settingsProvider.notifier).setThemeMode(ThemeMode.dark);
                Navigator.pop(context);
              },
            ),
            _ThemeOption(
              label: 'Sistem Varsayılanı',
              icon: Icons.contrast_outlined,
              isSelected: currentTheme == ThemeMode.system,
              onTap: () {
                ref
                    .read(settingsProvider.notifier)
                    .setThemeMode(ThemeMode.system);
                Navigator.pop(context);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _ThemeOption extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _ThemeOption({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: context.textPrimary),
      title: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: context.textPrimary,
        ),
      ),
      trailing: isSelected
          ? Icon(Icons.check_circle, color: context.accentGreen, size: 22)
          : null,
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
    );
  }
}

/// Şifreli yerel yedekleme özeti bottom sheet'i.
class SettingsBackupSheet extends StatelessWidget {
  final CapitalState state;

  const SettingsBackupSheet({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final dateStr =
        '${now.day.toString().padLeft(2, '0')}.${now.month.toString().padLeft(2, '0')}.${now.year} '
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const _SheetDragHandle(),
            const SizedBox(height: 20),
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: context.isDark
                    ? context.accentGreen.withValues(alpha: 0.18)
                    : AppColors.secondaryFixed,
              ),
              child: Icon(
                Icons.check_circle_outline,
                size: 32,
                color: context.accentGreen,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Yedek Hazır',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: context.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '$dateStr tarihinde oluşturuldu',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: context.textMuted,
              ),
            ),
            const SizedBox(height: 20),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: context.surfaceLowColor,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                children: [
                  _BackupRow(
                    'Toplam Sermaye',
                    CalculationUtils.formatCurrency(state.totalCapital),
                  ),
                  const SizedBox(height: 8),
                  _BackupRow(
                    'İşlem Sayısı',
                    '${state.recentTransactions.length} kayıt',
                  ),
                  const SizedBox(height: 8),
                  _BackupRow(
                    'Kalan Sermaye',
                    CalculationUtils.formatCurrency(state.remainingCapital),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: context.primaryButtonBg,
                  foregroundColor: context.primaryButtonFg,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () => Navigator.pop(context),
                child: const Text(
                  'Tamam',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BackupRow extends StatelessWidget {
  final String label;
  final String value;

  const _BackupRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              color: context.textMuted,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: context.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
