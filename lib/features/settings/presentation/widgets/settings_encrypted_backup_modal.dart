import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/providers/database_provider.dart';
import '../../../../core/providers/settings_provider.dart';
import '../../../../core/theme/theme_colors.dart';
import '../../../../core/utils/app_toast.dart';
import '../../../../services/encrypted_backup_service.dart';
import '../../../dashboard/providers/capital_provider.dart';
import '../../../debts/providers/debts_provider.dart';
import '../../../subscriptions/providers/subscriptions_provider.dart';
import '../../../transactions/providers/account_provider.dart';

enum _BackupModalTab { export, restore }

/// PBKDF2-HMAC-SHA256 + AES-256-GCM (.leitabackup) dışa ve içe aktarım alt paneli.
class SettingsEncryptedBackupModal extends ConsumerStatefulWidget {
  const SettingsEncryptedBackupModal({super.key});

  static Future<void> show(BuildContext context) {
    HapticFeedback.selectionClick();
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const SettingsEncryptedBackupModal(),
    );
  }

  @override
  ConsumerState<SettingsEncryptedBackupModal> createState() =>
      _SettingsEncryptedBackupModalState();
}

class _SettingsEncryptedBackupModalState
    extends ConsumerState<SettingsEncryptedBackupModal> {
  _BackupModalTab _activeTab = _BackupModalTab.export;

  // Dışa aktarım alanları
  final _exportPassController = TextEditingController();
  final _exportConfirmController = TextEditingController();
  bool _obscureExportPass = true;
  bool _obscureExportConfirm = true;

  // Geri yükleme alanları
  final _restorePassController = TextEditingController();
  bool _obscureRestorePass = true;
  BackupRestoreMode _restoreMode = BackupRestoreMode.merge;
  String? _selectedFileName;
  String? _selectedFileContent;

  bool _isBusy = false;
  String? _errorMessage;
  String? _successMessage;

  @override
  void dispose() {
    _exportPassController.dispose();
    _exportConfirmController.dispose();
    _restorePassController.dispose();
    super.dispose();
  }

  void _switchTab(_BackupModalTab tab) {
    if (_isBusy || _activeTab == tab) return;
    HapticFeedback.selectionClick();
    setState(() {
      _activeTab = tab;
      _errorMessage = null;
      _successMessage = null;
    });
  }

  Future<void> _handleExport() async {
    if (_isBusy) return;
    final pass = _exportPassController.text;
    final confirm = _exportConfirmController.text;

    if (pass.length < EncryptedBackupService.minPassphraseLength) {
      setState(() {
        _errorMessage =
            'Yedek parolası en az ${EncryptedBackupService.minPassphraseLength} karakter olmalıdır.';
        _successMessage = null;
      });
      return;
    }
    if (pass != confirm) {
      setState(() {
        _errorMessage = 'Girdiğiniz parolalar eşleşmiyor.';
        _successMessage = null;
      });
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _isBusy = true;
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      final db = ref.read(appDatabaseProvider);
      final res = await EncryptedBackupService.instance.exportToFile(db, pass);

      // Cihaz içi kalıcı yedek kopyasını da <appDocsDir>/backups/ altına kaydet
      try {
        final docsDir = await getApplicationDocumentsDirectory();
        final backupsDir = Directory(p.join(docsDir.path, 'backups'));
        if (!await backupsDir.exists()) {
          await backupsDir.create(recursive: true);
        }
        final localCopy = File(
          p.join(backupsDir.path, p.basename(res.file.path)),
        );
        await res.file.copy(localCopy.path);
      } catch (_) {}

      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile(res.file.path, mimeType: 'application/octet-stream'),
          ],
          text: 'LeitaWalleT Şifreli Yedeğim',
        ),
      );
      if (!mounted) return;
      final successText =
          'Şifreli yedek oluşturuldu (${res.summary.totalRecords} kayıt).';
      setState(() {
        _successMessage = successText;
        _exportPassController.clear();
        _exportConfirmController.clear();
      });
      AppToast.showSuccess(context, successText);
    } on BackupException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
      AppToast.showError(context, e.message);
    } catch (e) {
      if (!mounted) return;
      final msg = 'Yedek dışa aktarılamadı: $e';
      setState(() => _errorMessage = msg);
      AppToast.showError(context, msg);
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  Future<void> _pickBackupFile() async {
    if (_isBusy) return;
    HapticFeedback.selectionClick();
    setState(() {
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      final files = await FilePicker.pickFiles(type: FileType.any);
      if (files.isEmpty) return;

      final picked = files.first;
      Uint8List bytes;
      final pickedPath = picked.path;
      if (pickedPath != null && pickedPath.isNotEmpty) {
        final file = File(pickedPath);
        if (await file.exists()) {
          bytes = await file.readAsBytes();
        } else {
          bytes = await picked.readAsBytes();
        }
      } else {
        bytes = await picked.readAsBytes();
      }

      final content = utf8.decode(bytes);
      if (content.trim().isEmpty) {
        if (!mounted) return;
        const emptyMsg = 'Seçilen yedek dosyası boş.';
        setState(() {
          _selectedFileName = null;
          _selectedFileContent = null;
          _errorMessage = emptyMsg;
        });
        AppToast.showWarning(context, emptyMsg);
        return;
      }

      if (!mounted) return;
      setState(() {
        _selectedFileName = picked.name;
        _selectedFileContent = content;
      });
    } on FormatException {
      if (!mounted) return;
      const formatMsg = 'Seçilen dosya geçerli bir .leitabackup metni değil.';
      setState(() {
        _selectedFileName = null;
        _selectedFileContent = null;
        _errorMessage = formatMsg;
      });
      AppToast.showError(context, formatMsg);
    } catch (e) {
      if (!mounted) return;
      final msg = 'Dosya seçilemedi: $e';
      setState(() => _errorMessage = msg);
      AppToast.showError(context, msg);
    }
  }

  Future<void> _handleRestore() async {
    if (_isBusy) return;
    final content = _selectedFileContent;
    final pass = _restorePassController.text;

    if (content == null || content.trim().isEmpty) {
      setState(() {
        _errorMessage = 'Lütfen önce bir .leitabackup dosyası seçin.';
        _successMessage = null;
      });
      return;
    }
    if (pass.length < EncryptedBackupService.minPassphraseLength) {
      setState(() {
        _errorMessage =
            'Yedek parolası en az ${EncryptedBackupService.minPassphraseLength} karakter olmalıdır.';
        _successMessage = null;
      });
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _isBusy = true;
      _errorMessage = null;
      _successMessage = null;
    });

    final navigator = Navigator.of(context);

    try {
      final db = ref.read(appDatabaseProvider);
      final summary = await EncryptedBackupService.instance.restoreFromContent(
        db: db,
        content: content,
        passphrase: pass,
        mode: _restoreMode,
      );

      await ref.read(accountsProvider.notifier).loadAccounts();
      await ref.read(capitalProvider.notifier).reload();
      await ref.read(subscriptionsProvider.notifier).reload();
      await ref.read(debtsProvider.notifier).reload();
      ref.invalidate(settingsProvider);

      if (!mounted) return;
      HapticFeedback.mediumImpact();
      AppToast.showSuccess(
        context,
        'Yedek geri yüklendi (${summary.accountsCount} hesap, ${summary.transactionsCount} işlem).',
      );
      navigator.pop();
    } on BackupException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
      AppToast.showError(context, e.message);
    } catch (e) {
      if (!mounted) return;
      final msg = 'Geri yükleme başarısız: $e';
      setState(() => _errorMessage = msg);
      AppToast.showError(context, msg);
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 14, 20, 24 + bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: context.borderSubtle,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Şifreli Yerel Yedek (.leitabackup)',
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
              'PBKDF2 + AES-256-GCM ile parola korumalı tam cihaz yedeği.',
              style: TextStyle(
                fontSize: 12,
                color: context.textMuted,
              ),
            ),
            const SizedBox(height: 16),

            // Sekme seçici
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: context.surfaceLowColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _TabButton(
                      label: 'Dışa Aktar',
                      icon: Icons.upload_file_outlined,
                      selected: _activeTab == _BackupModalTab.export,
                      onTap: () => _switchTab(_BackupModalTab.export),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: _TabButton(
                      label: 'Geri Yükle',
                      icon: Icons.download_for_offline_outlined,
                      selected: _activeTab == _BackupModalTab.restore,
                      onTap: () => _switchTab(_BackupModalTab.restore),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            if (_errorMessage != null) ...[
              _StatusBanner(
                message: _errorMessage!,
                isError: true,
              ),
              const SizedBox(height: 12),
            ],
            if (_successMessage != null) ...[
              _StatusBanner(
                message: _successMessage!,
                isError: false,
              ),
              const SizedBox(height: 12),
            ],

            if (_activeTab == _BackupModalTab.export)
              _buildExportSection()
            else
              _buildRestoreSection(),
          ],
        ),
      ),
    );
  }

  Widget _buildExportSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Yedek dosyanızı açmak için kullanacağınız güçlü bir parola belirleyin. Parola unutulursa yedek çözülemez.',
          style: TextStyle(
            fontSize: 12,
            color: context.textMuted,
          ),
        ),
        const SizedBox(height: 14),
        _PassphraseField(
          controller: _exportPassController,
          label: 'Yedek Parolası (en az 4 karakter)',
          obscure: _obscureExportPass,
          enabled: !_isBusy,
          onToggleObscure: () =>
              setState(() => _obscureExportPass = !_obscureExportPass),
        ),
        const SizedBox(height: 12),
        _PassphraseField(
          controller: _exportConfirmController,
          label: 'Parolayı Doğrula',
          obscure: _obscureExportConfirm,
          enabled: !_isBusy,
          onToggleObscure: () =>
              setState(() => _obscureExportConfirm = !_obscureExportConfirm),
        ),
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: context.primaryButtonBg,
              foregroundColor: context.primaryButtonFg,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: _isBusy ? null : _handleExport,
            icon: _isBusy
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: context.primaryButtonFg,
                    ),
                  )
                : const Icon(Icons.enhanced_encryption_outlined, size: 18),
            label: Text(
              _isBusy ? 'Şifreleniyor...' : 'Yedeği Oluştur ve Paylaş',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRestoreSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: _isBusy ? null : _pickBackupFile,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: context.surfaceLowColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _selectedFileName != null
                    ? context.accentGreen
                    : context.borderSubtle,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  _selectedFileName != null
                      ? Icons.description_outlined
                      : Icons.folder_open_outlined,
                  size: 20,
                  color: _selectedFileName != null
                      ? context.accentGreen
                      : context.textPrimary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _selectedFileName ?? '.leitabackup Dosyası Seç',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: _selectedFileName != null
                          ? context.textPrimary
                          : context.textMuted,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  _selectedFileName != null ? 'Değiştir' : 'Gözat',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: context.accentPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'Geri Yükleme Modu',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: context.textMuted,
          ),
        ),
        const SizedBox(height: 8),
        _RestoreModeTile(
          title: 'Birleştir — Mevcut Verileri Koru',
          subtitle: 'Mevcut veriler korunur, yalnızca eksik kayıtlar eklenir.',
          selected: _restoreMode == BackupRestoreMode.merge,
          enabled: !_isBusy,
          onTap: () => setState(() => _restoreMode = BackupRestoreMode.merge),
        ),
        const SizedBox(height: 8),
        _RestoreModeTile(
          title: 'Üzerine Yaz',
          subtitle: 'Mevcut yerel veriler temizlenip yedek birebir yüklenir.',
          selected: _restoreMode == BackupRestoreMode.replace,
          isDestructive: true,
          enabled: !_isBusy,
          onTap: () => setState(() => _restoreMode = BackupRestoreMode.replace),
        ),
        const SizedBox(height: 14),
        _PassphraseField(
          controller: _restorePassController,
          label: 'Yedek Parolası',
          obscure: _obscureRestorePass,
          enabled: !_isBusy,
          onToggleObscure: () =>
              setState(() => _obscureRestorePass = !_obscureRestorePass),
        ),
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: _restoreMode == BackupRestoreMode.replace
                  ? context.accentRed
                  : context.accentGreen,
              foregroundColor: context.primaryButtonFg,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: _isBusy ? null : _handleRestore,
            icon: _isBusy
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: context.primaryButtonFg,
                    ),
                  )
                : const Icon(Icons.restore_outlined, size: 18),
            label: Text(
              _isBusy ? 'Geri Yükleniyor...' : 'Yedeği Çöz ve Geri Yükle',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );
  }
}

class _TabButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _TabButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: selected ? context.cardColor : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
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
              size: 16,
              color: selected ? context.textPrimary : context.textMuted,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: selected ? context.textPrimary : context.textMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PassphraseField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final bool obscure;
  final bool enabled;
  final VoidCallback onToggleObscure;

  const _PassphraseField({
    required this.controller,
    required this.label,
    required this.obscure,
    required this.enabled,
    required this.onToggleObscure,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      enabled: enabled,
      autocorrect: false,
      enableSuggestions: false,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: context.surfaceLowColor,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        suffixIcon: IconButton(
          onPressed: enabled ? onToggleObscure : null,
          icon: Icon(
            obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
            size: 18,
            color: context.textMuted,
          ),
        ),
      ),
    );
  }
}

class _RestoreModeTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool selected;
  final bool isDestructive;
  final bool enabled;
  final VoidCallback onTap;

  const _RestoreModeTile({
    required this.title,
    required this.subtitle,
    required this.selected,
    this.isDestructive = false,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final activeColor = isDestructive ? context.accentRed : context.accentGreen;
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? activeColor.withValues(alpha: 0.06)
              : context.surfaceLowColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? activeColor : context.borderSubtle,
          ),
        ),
        child: Row(
          children: [
            Icon(
              selected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              size: 18,
              color: selected ? activeColor : context.textMuted,
            ),
            const SizedBox(width: 10),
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
                      color: selected && isDestructive
                          ? context.accentRed
                          : context.textPrimary,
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
          ],
        ),
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  final String message;
  final bool isError;

  const _StatusBanner({
    required this.message,
    required this.isError,
  });

  @override
  Widget build(BuildContext context) {
    final color = isError ? context.accentRed : context.accentGreen;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isError ? Icons.error_outline : Icons.check_circle_outline,
            size: 18,
            color: color,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
