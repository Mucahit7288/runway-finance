import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/theme_colors.dart';
import '../../../../core/utils/app_toast.dart';
import '../../../../services/ai_vision_service.dart';
import '../../../../widgets/voice_command_sheet.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../providers/account_provider.dart';

/// Hesap ekleme veya düzenleme bottom sheet'i (AI ekran görüntüsü okuma destekli).
class WalletAddAccountSheet extends ConsumerStatefulWidget {
  final AccountItem? accountToEdit;

  const WalletAddAccountSheet({super.key, this.accountToEdit});

  /// Hesap ekleme / düzenleme sheet'ini açar.
  static Future<void> show(
    BuildContext context, {
    AccountItem? accountToEdit,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => WalletAddAccountSheet(accountToEdit: accountToEdit),
    );
  }

  /// Hesap silme onay iletişim kutusunu gösterir.
  static Future<void> confirmDelete(
    BuildContext context,
    WidgetRef ref,
    AccountItem account,
  ) {
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Hesabı Sil',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: ctx.textPrimary,
          ),
        ),
        content: Text(
          '\'${account.name}\' hesabını silmek istediğinize emin misiniz? Bu işlem geri alınamaz.',
          style: TextStyle(
            fontSize: 14,
            color: ctx.textMuted,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Vazgeç',
              style: TextStyle(color: ctx.textMuted),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              ref.read(accountsProvider.notifier).deleteAccount(account.id);
              AppToast.showSuccess(
                context,
                '\'${account.name}\' hesabı silindi.',
              );
            },
            child: const Text('Sil'),
          ),
        ],
      ),
    );
  }

  @override
  ConsumerState<WalletAddAccountSheet> createState() =>
      _WalletAddAccountSheetState();
}

class _WalletAddAccountSheetState extends ConsumerState<WalletAddAccountSheet> {
  late String _selectedType;
  late final TextEditingController _nameCtrl;
  late final TextEditingController _balanceCtrl;
  late final TextEditingController _ibanCtrl;

  final List<String> _accountTypes = const [
    'Banka Hesabı',
    'Kredi Kartı',
    'Nakit Cüzdan',
    'Yatırım Hesabı',
  ];

  bool _isAiScanning = false;

  @override
  void initState() {
    super.initState();
    final edit = widget.accountToEdit;
    _selectedType = edit?.type ?? 'Banka Hesabı';
    _nameCtrl = TextEditingController(text: edit?.name ?? '');
    _balanceCtrl = TextEditingController(
      text: edit != null
          ? edit.balance.toStringAsFixed(2).replaceAll('.', ',')
          : '',
    );
    _ibanCtrl = TextEditingController(text: edit?.iban ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _balanceCtrl.dispose();
    _ibanCtrl.dispose();
    super.dispose();
  }

  Future<void> _scanAccountWithAi() async {
    final picker = ImagePicker();
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: context.surfaceLowColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Banka Ekran Görüntüsü Yükle',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: ctx.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: Icon(
                  Icons.photo_library_outlined,
                  color: ctx.accentPrimary,
                ),
                title: Text(
                  'Galeriden Seç',
                  style: TextStyle(color: ctx.textPrimary),
                ),
                onTap: () => Navigator.pop(ctx, ImageSource.gallery),
              ),
              ListTile(
                leading: Icon(
                  Icons.camera_alt_outlined,
                  color: ctx.accentPrimary,
                ),
                title: Text(
                  'Kamera ile Çek',
                  style: TextStyle(color: ctx.textPrimary),
                ),
                onTap: () => Navigator.pop(ctx, ImageSource.camera),
              ),
            ],
          ),
        ),
      ),
    );

    if (source == null) return;
    try {
      final picked = await picker.pickImage(source: source);
      if (picked == null) return;

      setState(() => _isAiScanning = true);
      final apiKey = ref.read(authProvider).geminiApiKey;
      final file = File(picked.path);
      final result = await AiVisionService.instance.analyzeAccountScreenshot(
        image: file,
        apiKey: apiKey,
      );

      if (!mounted) return;
      final parsedBalance = (result['balance'] as num?)?.toDouble() ?? 0.0;
      setState(() {
        _isAiScanning = false;
        if (result['accountName'] != null &&
            result['accountName'].toString().isNotEmpty) {
          _nameCtrl.text = result['accountName'].toString();
        } else if (result['bankName'] != null) {
          _nameCtrl.text = result['bankName'].toString();
        }
        if (result['accountType'] != null) {
          final t = result['accountType'].toString();
          if (_accountTypes.contains(t)) {
            _selectedType = t;
          }
        }
        if (parsedBalance > 0) {
          _balanceCtrl.text =
              parsedBalance.toStringAsFixed(2).replaceAll('.', ',');
        }
      });

      if (parsedBalance <= 0) {
        AppToast.showWarning(
          context,
          result['note']?.toString().isNotEmpty == true
              ? result['note'].toString()
              : 'Bakiye otomatik okunamadı, lütfen bakiyeyi manuel girin.',
        );
        return;
      }

      AppToast.showSuccess(
        context,
        '✨ Hesap bilgileri ekran görüntüsünden aktarıldı!',
      );
    } catch (e) {
      if (mounted) {
        setState(() => _isAiScanning = false);
        AppToast.showError(context, 'Görsel okunamadı: $e');
      }
    }
  }

  void _fillWithVoice() {
    VoiceCommandSheet.show(
      context,
      ref,
      mode: VoiceCommandMode.addAccount,
      onAccountParsed: (cmd) {
        if (!mounted) return;
        setState(() {
          final name = cmd.bankOrAccountName?.trim();
          if (name != null && name.isNotEmpty) {
            _nameCtrl.text = name;
          }
          final parsedType = cmd.accountType;
          if (parsedType != null && _accountTypes.contains(parsedType)) {
            _selectedType = parsedType;
          }
          if (cmd.amount != null && cmd.amount! > 0) {
            _balanceCtrl.text =
                cmd.amount!.toStringAsFixed(2).replaceAll('.', ',');
          }
        });
        AppToast.showInfo(
          context,
          'Sesli komuttan hesap bilgileri dolduruldu.',
        );
      },
    );
  }

  Future<void> _submit() async {
    HapticFeedback.mediumImpact();
    final name = _nameCtrl.text.trim();
    final rawBalance =
        _balanceCtrl.text.replaceAll('.', '').replaceAll(',', '.');
    final balance = double.tryParse(rawBalance) ?? 0.0;
    final iban =
        (_selectedType == 'Nakit Cüzdan' || _ibanCtrl.text.trim().isEmpty)
            ? null
            : _ibanCtrl.text.trim();

    if (name.isEmpty) {
      AppToast.showWarning(context, 'Lütfen hesap adını girin.');
      return;
    }

    final notifier = ref.read(accountsProvider.notifier);
    if (widget.accountToEdit != null) {
      await notifier.updateAccount(
        id: widget.accountToEdit!.id,
        name: name,
        type: _selectedType,
        balance: balance,
        iban: iban,
      );
      if (mounted) {
        Navigator.pop(context);
        AppToast.showSuccess(context, '\'$name\' hesabı güncellendi.');
      }
    } else {
      await notifier.addAccount(
        name: name,
        type: _selectedType,
        balance: balance,
        iban: iban,
      );
      if (mounted) {
        Navigator.pop(context);
        AppToast.showSuccess(context, '\'$name\' hesabı başarıyla eklendi!');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.accountToEdit != null;

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: context.borderSubtle,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              isEdit ? 'Hesabı Düzenle' : 'Yeni Hesap Ekle',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: context.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Banka hesabı, kredi kartı veya nakit cüzdanınızı tanımlayın.',
              style: TextStyle(
                fontSize: 13,
                color: context.textMuted,
              ),
            ),
            if (!isEdit) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: InkWell(
                      onTap: _isAiScanning ? null : _scanAccountWithAi,
                      borderRadius: BorderRadius.circular(24),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: 11,
                          horizontal: 12,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              context.accentPrimary.withValues(alpha: 0.08),
                              context.isDark
                                  ? context.surfaceMidColor
                                  : AppColors.surfaceContainerHigh,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: context.accentPrimary.withValues(alpha: 0.18),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (_isAiScanning) ...[
                              const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              ),
                              const SizedBox(width: 6),
                            ],
                            Flexible(
                              child: Text(
                                _isAiScanning
                                    ? 'Analiz Ediliyor...'
                                    : '📸 Görselden Ekle (AI)',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: context.accentPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: InkWell(
                      onTap: _isAiScanning ? null : _fillWithVoice,
                      borderRadius: BorderRadius.circular(24),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: 11,
                          horizontal: 12,
                        ),
                        decoration: BoxDecoration(
                          color: context.accentGreen.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: context.accentGreen.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Flexible(
                              child: Text(
                                '🎙️ Sesle Ekle',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: context.accentGreen,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 16),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _accountTypes.map((type) {
                  final isSelected = _selectedType == type;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(type),
                      selected: isSelected,
                      onSelected: (val) {
                        if (val) setState(() => _selectedType = type);
                      },
                      selectedColor: context.primaryButtonBg,
                      backgroundColor: context.surfaceLowColor,
                      checkmarkColor: context.primaryButtonFg,
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isSelected
                            ? context.primaryButtonFg
                            : context.textPrimary,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: BorderSide.none,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _nameCtrl,
              style: TextStyle(color: context.textPrimary, fontSize: 14),
              decoration: InputDecoration(
                labelText: 'Hesap Adı',
                hintText: 'Örn: Akbank, Ziraat, Nakit',
                hintStyle: TextStyle(color: context.textMuted),
                labelStyle: TextStyle(
                  fontSize: 13,
                  color: context.textMuted,
                ),
                filled: true,
                fillColor: context.surfaceLowColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
              ),
            ),
            if (_selectedType != 'Nakit Cüzdan') ...[
              const SizedBox(height: 10),
              TextField(
                controller: _ibanCtrl,
                keyboardType: _selectedType == 'Kredi Kartı'
                    ? TextInputType.number
                    : TextInputType.text,
                style: TextStyle(color: context.textPrimary, fontSize: 14),
                decoration: InputDecoration(
                  labelText: _selectedType == 'Kredi Kartı'
                      ? 'Kart Son 4 Hanesi (Opsiyonel)'
                      : 'IBAN Numarası (Opsiyonel)',
                  hintText: _selectedType == 'Kredi Kartı'
                      ? 'Örn: 4821'
                      : 'Örn: TR82 0001 ...',
                  hintStyle: TextStyle(color: context.textMuted),
                  labelStyle: TextStyle(
                    fontSize: 13,
                    color: context.textMuted,
                  ),
                  filled: true,
                  fillColor: context.surfaceLowColor,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 10),
            TextField(
              controller: _balanceCtrl,
              style: TextStyle(color: context.textPrimary, fontSize: 14),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Güncel Bakiye (₺)',
                hintText: '0,00',
                hintStyle: TextStyle(color: context.textMuted),
                prefixText: '₺ ',
                prefixStyle: TextStyle(color: context.textPrimary),
                labelStyle: TextStyle(
                  fontSize: 13,
                  color: context.textMuted,
                ),
                filled: true,
                fillColor: context.surfaceLowColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: Material(
                color: context.primaryButtonBg,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  onTap: _submit,
                  borderRadius: BorderRadius.circular(14),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Center(
                      child: Text(
                        isEdit ? 'Değişiklikleri Kaydet' : 'Hesabı Ekle',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: context.primaryButtonFg,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
