import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/theme_colors.dart';
import '../../../../services/ai_vision_service.dart';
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
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('\'${account.name}\' hesabı silindi.'),
                  duration: const Duration(seconds: 2),
                ),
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result['note']?.toString().isNotEmpty == true
                  ? result['note'].toString()
                  : 'Bakiye otomatik okunamadı, lütfen bakiyeyi manuel girin.',
            ),
            backgroundColor: AppColors.error,
          ),
        );
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '✨ Hesap bilgileri ekran görüntüsünden aktarıldı!',
            style: TextStyle(color: context.primaryButtonFg),
          ),
          backgroundColor: context.primaryButtonBg,
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _isAiScanning = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Görsel okunamadı: $e')),
        );
      }
    }
  }

  Future<void> _submit() async {
    HapticFeedback.mediumImpact();
    final name = _nameCtrl.text.trim();
    final rawBalance =
        _balanceCtrl.text.replaceAll('.', '').replaceAll(',', '.');
    final balance = double.tryParse(rawBalance) ?? 0.0;
    final iban = _ibanCtrl.text.trim().isEmpty ? null : _ibanCtrl.text.trim();

    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen hesap adını girin.')),
      );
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
        final snackFg =
            context.isDark ? const Color(0xFF0E1117) : Colors.white;
        final snackBg = context.accentGreen;
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '\'$name\' hesabı güncellendi.',
              style: TextStyle(color: snackFg),
            ),
            backgroundColor: snackBg,
          ),
        );
      }
    } else {
      await notifier.addAccount(
        name: name,
        type: _selectedType,
        balance: balance,
        iban: iban,
      );
      if (mounted) {
        final snackFg =
            context.isDark ? const Color(0xFF0E1117) : Colors.white;
        final snackBg = context.accentGreen;
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '\'$name\' hesabı başarıyla eklendi!',
              style: TextStyle(color: snackFg),
            ),
            backgroundColor: snackBg,
          ),
        );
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
              InkWell(
                onTap: _isAiScanning ? null : _scanAccountWithAi,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 16,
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
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: context.accentPrimary.withValues(alpha: 0.15),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (_isAiScanning)
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      else
                        Icon(
                          Icons.auto_awesome,
                          size: 20,
                          color: context.accentPrimary,
                        ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          _isAiScanning
                              ? 'Görsel Analiz Ediliyor...'
                              : '📸 Ekran Görüntüsü ile Otomatik Ekle (AI)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: context.accentPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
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
            const SizedBox(height: 10),
            TextField(
              controller: _ibanCtrl,
              style: TextStyle(color: context.textPrimary, fontSize: 14),
              decoration: InputDecoration(
                labelText: 'IBAN veya Kart Numarası (Opsiyonel)',
                hintText: 'Örn: TR82 ... veya •••• 1234',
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
