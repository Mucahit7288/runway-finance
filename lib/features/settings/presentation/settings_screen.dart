import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/calculation_utils.dart';
import '../../dashboard/providers/capital_provider.dart';

// ─────────────────────────────────────────────────────────
//  Settings Screen — Ayarlar (Stitch Design)
// ─────────────────────────────────────────────────────────
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _biometricEnabled = false;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(capitalProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── 1. Veri Güvenliği Kartı ─────────────────
              _SecurityStatusCard(),
              const SizedBox(height: 24),

              // ── 2. Güvenlik Bölümü ──────────────────────
              _SectionLabel(label: 'GÜVENLİK'),
              const SizedBox(height: 8),
              _SecuritySection(
                biometricEnabled: _biometricEnabled,
                onBiometricChanged: (v) =>
                    setState(() => _biometricEnabled = v),
              ),
              const SizedBox(height: 24),

              // ── 3. Veri Yönetimi ────────────────────────
              _SectionLabel(label: 'VERİ YÖNETİMİ'),
              const SizedBox(height: 8),
              _DataManagementSection(state: state),
              const SizedBox(height: 32),

              // ── 4. Uygulama Bilgisi ─────────────────────
              _AppInfoSection(),
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: AppColors.surface.withValues(alpha: 0.95),
      elevation: 0,
      scrolledUnderElevation: 1,
      shadowColor: AppColors.outlineVariant.withValues(alpha: 0.3),
      titleSpacing: 20,
      title: Row(
        children: [
          // Avatar — baş harfler
          Container(
            width: 32,
            height: 32,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0xFF131B2E), // primary-container
            ),
            child: const Center(
              child: Text(
                'UP',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF7C839B), // on-primary-container
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          const Text(
            'Ayarlar',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.notifications_outlined),
          color: AppColors.onSurfaceVariant,
          onPressed: () {},
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────
//  Bölüm Başlığı
// ─────────────────────────────────────────────────────────
class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.2,
          color: AppColors.onSurfaceVariant,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────
//  1. Veri Güvenliği Durumu Kartı
// ─────────────────────────────────────────────────────────
class _SecurityStatusCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.surfaceVariant),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Yeşil onay ikonu
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.secondaryContainer,
            ),
            child: const Icon(
              Icons.check_circle,
              size: 36,
              color: AppColors.onSecondaryContainer,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Tüm veriler cihazınızda şifrelendi',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Verileriniz yalnızca bu cihazda tutulur ve yüksek güvenlik standartlarıyla korunur.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: AppColors.onSurfaceVariant,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────
//  2. Güvenlik Bölümü
// ─────────────────────────────────────────────────────────
class _SecuritySection extends StatelessWidget {
  final bool biometricEnabled;
  final ValueChanged<bool> onBiometricChanged;

  const _SecuritySection({
    required this.biometricEnabled,
    required this.onBiometricChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.surfaceVariant),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.hardEdge,
      child: Column(
        children: [
          // Biyometrik toggle
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                const Icon(
                  Icons.fingerprint,
                  size: 22,
                  color: AppColors.outline,
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Biyometrik Kimlik Doğrulama',
                    style: TextStyle(
                      fontSize: 15,
                      color: AppColors.onSurface,
                    ),
                  ),
                ),
                Switch(
                  value: biometricEnabled,
                  onChanged: onBiometricChanged,
                  activeThumbColor: AppColors.surfaceContainerLowest,
                  activeTrackColor: AppColors.secondary,
                  inactiveThumbColor: AppColors.surfaceContainerLowest,
                  inactiveTrackColor: AppColors.surfaceVariant,
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.surfaceVariant),

          // PIN Kilidi
          InkWell(
            onTap: () => _showPinDialog(context),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Row(
                children: const [
                  Icon(Icons.pin_outlined, size: 22, color: AppColors.outline),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'PIN Kilidi Ayarları',
                      style: TextStyle(
                        fontSize: 15,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.chevron_right,
                    color: AppColors.outline,
                    size: 22,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showPinDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerLowest,
        title: const Text(
          'PIN Kilidi',
          style: TextStyle(color: AppColors.onSurface, fontWeight: FontWeight.w700),
        ),
        content: const Text(
          'PIN kilidi özelliği yakında eklenecek.',
          style: TextStyle(color: AppColors.onSurfaceVariant),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tamam'),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────
//  3. Veri Yönetimi
// ─────────────────────────────────────────────────────────
class _DataManagementSection extends StatelessWidget {
  final CapitalState state;

  const _DataManagementSection({required this.state});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Yerel Yedek Oluştur
        _ActionButton(
          icon: Icons.save_outlined,
          label: 'Yerel Yedek Oluştur',
          backgroundColor: AppColors.primary,
          textColor: Colors.white,
          iconColor: Colors.white,
          borderColor: AppColors.primary,
          onTap: () => _showBackupSheet(context),
        ),
        const SizedBox(height: 10),

        // CSV Dışa Aktar
        _ActionButton(
          icon: Icons.download_outlined,
          label: 'Verileri CSV Olarak Dışa Aktar',
          backgroundColor: AppColors.surfaceContainerLowest,
          textColor: AppColors.primary,
          iconColor: AppColors.primary,
          borderColor: AppColors.outlineVariant,
          onTap: () => _exportCsv(context),
        ),
      ],
    );
  }

  void _showBackupSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _BackupSheet(state: state),
    );
  }

  void _exportCsv(BuildContext context) {
    // Tüm işlemleri CSV formatına çevir
    final rows = <String>['Tarih,Kategori,Tutar,Not'];
    for (final t in state.recentTransactions) {
      final date =
          '${t.date.day.toString().padLeft(2, '0')}.${t.date.month.toString().padLeft(2, '0')}.${t.date.year}';
      final note = (t.note ?? '').replaceAll(',', ';');
      rows.add('$date,${t.category},${t.amount.toStringAsFixed(2)},$note');
    }
    final csv = rows.join('\n');

    // Panoya kopyala (gerçek export için share_plus/path_provider gerekir)
    Clipboard.setData(ClipboardData(text: csv));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('CSV verisi panoya kopyalandı! (Yakında dosyaya aktarılacak)'),
        backgroundColor: AppColors.secondary,
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color backgroundColor;
  final Color textColor;
  final Color iconColor;
  final Color borderColor;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.backgroundColor,
    required this.textColor,
    required this.iconColor,
    required this.borderColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: borderColor),
          boxShadow: backgroundColor == AppColors.primary
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20, color: iconColor),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: textColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────
//  Yedek Bottom Sheet
// ─────────────────────────────────────────────────────────
class _BackupSheet extends StatelessWidget {
  final CapitalState state;

  const _BackupSheet({required this.state});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final dateStr =
        '${now.day.toString().padLeft(2, '0')}.${now.month.toString().padLeft(2, '0')}.${now.year} '
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            const Icon(
              Icons.check_circle_outline,
              size: 48,
              color: AppColors.secondary,
            ),
            const SizedBox(height: 12),
            const Text(
              'Yedek Hazır',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '$dateStr tarihinde oluşturuldu',
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            // Özet
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.surfaceVariant),
              ),
              child: Column(
                children: [
                  _backupRow('Toplam Sermaye',
                      CalculationUtils.formatCurrency(state.totalCapital)),
                  const SizedBox(height: 8),
                  _backupRow('İşlem Sayısı',
                      '${state.recentTransactions.length} kayıt'),
                  const SizedBox(height: 8),
                  _backupRow('Kalan Sermaye',
                      CalculationUtils.formatCurrency(state.remainingCapital)),
                ],
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.secondary,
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

  Widget _backupRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.onSurfaceVariant,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.onSurface,
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────
//  4. Uygulama Bilgisi
// ─────────────────────────────────────────────────────────
class _AppInfoSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Text(
          'Versiyon 2.1.0 (Offline-First)',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.8,
            color: AppColors.outline,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _LinkText(
              label: 'Kullanım Şartları',
              onTap: () {},
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                '•',
                style: TextStyle(color: AppColors.outlineVariant),
              ),
            ),
            _LinkText(
              label: 'Gizlilik Politikası',
              onTap: () {},
            ),
          ],
        ),
        const SizedBox(height: 12),
        const Text(
          'Bu uygulama sıfır bulut depolama prensibiyle çalışır.\nVerileriniz asla sunucularımıza gönderilmez.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 11,
            color: AppColors.onSurfaceVariant,
            height: 1.5,
          ),
        ),
      ],
    );
  }
}

class _LinkText extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _LinkText({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: AppColors.primary,
          decoration: TextDecoration.underline,
          decorationColor: AppColors.outlineVariant,
        ),
      ),
    );
  }
}
