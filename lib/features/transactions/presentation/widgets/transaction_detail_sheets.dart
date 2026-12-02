import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/theme_colors.dart';
import '../../../../core/utils/calculation_utils.dart';
import '../../../dashboard/providers/capital_provider.dart';

/// İşlem detay ekranı için alt sayfalar ve modallar.
class TransactionDetailSheets {
  const TransactionDetailSheets._();

  static void showDeleteConfirmSheet(
    BuildContext context, {
    required double amount,
    required VoidCallback onConfirmDelete,
  }) {
    HapticFeedback.mediumImpact();
    showModalBottomSheet(
      context: context,
      backgroundColor: context.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: sheetCtx.borderSubtle,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: sheetCtx.isDark
                    ? sheetCtx.accentRed.withValues(alpha: 0.18)
                    : AppColors.errorContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.delete_outline,
                size: 28,
                color: sheetCtx.accentRed,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'İşlemi Sil',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: sheetCtx.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${CalculationUtils.formatCurrency(amount)} tutarındaki işlem '
              'kalıcı olarak silinecek. Bu işlem geri alınamaz.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: sheetCtx.textMuted,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(sheetCtx).pop(),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: BorderSide(color: sheetCtx.borderSubtle),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      'Vazgeç',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: sheetCtx.textPrimary),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(sheetCtx).pop();
                      onConfirmDelete();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.error,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Evet, Sil',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static void showReceiptViewer(
    BuildContext context, {
    required TransactionEntry tx,
    required String refCode,
    required String formattedDate,
    required VoidCallback onShare,
  }) {
    HapticFeedback.lightImpact();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return Container(
          decoration: BoxDecoration(
            color: ctx.cardColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: ctx.borderSubtle.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: ctx.surfaceLowColor,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.receipt_long,
                            color: ctx.textPrimary,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'E-Arşiv Fiş & Makbuz',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: ctx.textPrimary,
                                ),
                              ),
                              Text(
                                'GİB Onaylı Elektronik Belge',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: ctx.accentGreen,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.close,
                      size: 20,
                      color: ctx.textMuted,
                    ),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: ctx.surfaceLowColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: ctx.borderSubtle.withValues(alpha: 0.4),
                  ),
                ),
                child: Column(
                  children: [
                    _ReceiptMetaRow(
                      label: 'İşletme / Kategori',
                      value: tx.category,
                      valueBold: true,
                    ),
                    const Divider(height: 18),
                    _ReceiptMetaRow(
                      label: 'Fiş Referansı',
                      value: refCode,
                      valueStyle: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.8,
                        color: ctx.textPrimary,
                      ),
                    ),
                    const Divider(height: 18),
                    _ReceiptMetaRow(
                      label: 'Tarih & Saat',
                      value: formattedDate,
                    ),
                    const Divider(height: 18),
                    const _ReceiptMetaRow(
                      label: 'Ödeme Kaynağı',
                      value: 'Vadesiz TL (•••• 4012)',
                    ),
                    const Divider(height: 18),
                    _ReceiptMetaRow(
                      label: 'KDV Dahil (%10)',
                      value: CalculationUtils.formatCurrency(tx.amount * 0.1),
                    ),
                    const Divider(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'TOPLAM TUTAR',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: ctx.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            CalculationUtils.formatCurrency(tx.amount),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: ctx.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    onShare();
                  },
                  icon: const Icon(Icons.share_outlined, size: 18),
                  label: const Text(
                    'Makbuzu Paylaş / PDF Olarak Kaydet',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: ctx.primaryButtonBg,
                    foregroundColor: ctx.primaryButtonFg,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  static void showEditNoteSheet(
    BuildContext context, {
    required String? initialNote,
    required ValueChanged<String> onSave,
  }) {
    HapticFeedback.lightImpact();
    final ctrl = TextEditingController(text: initialNote ?? '');
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;
        return Container(
          decoration: BoxDecoration(
            color: ctx.cardColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: EdgeInsets.fromLTRB(20, 12, 20, 24 + bottomInset),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: ctx.borderSubtle.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'İşlem Notunu Düzenle',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: ctx.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.close,
                      size: 20,
                      color: ctx.textMuted,
                    ),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                autofocus: true,
                maxLines: 3,
                style: TextStyle(
                  fontSize: 14,
                  color: ctx.textPrimary,
                ),
                decoration: InputDecoration(
                  hintText:
                      'Bu harcama ile ilgili bir not veya açıklama ekleyin...',
                  hintStyle: TextStyle(
                    fontSize: 13,
                    color: ctx.textMuted,
                  ),
                  filled: true,
                  fillColor: ctx.surfaceLowColor,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    final newNote = ctrl.text.trim();
                    Navigator.pop(ctx);
                    onSave(newNote);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: ctx.primaryButtonBg,
                    foregroundColor: ctx.primaryButtonFg,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Notu Kaydet',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    ).then((_) => ctrl.dispose());
  }

  static void showAddTagSheet(
    BuildContext context, {
    required List<String> tags,
    required ValueChanged<String> onToggleTag,
    required ValueChanged<String> onAddCustomTag,
  }) {
    HapticFeedback.lightImpact();
    const suggestedTags = [
      '#Yemek',
      '#Aylık',
      '#İş',
      '#Kişisel',
      '#Abonelik',
      '#Vergi',
      '#Hediye',
    ];
    final ctrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            return Container(
              decoration: BoxDecoration(
                color: sheetCtx.cardColor,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: EdgeInsets.fromLTRB(20, 12, 20, 24 + bottomInset),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: sheetCtx.borderSubtle.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Etiket Ekle',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: sheetCtx.textPrimary,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          Icons.close,
                          size: 20,
                          color: sheetCtx.textMuted,
                        ),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Önerilen Etiketler:',
                    style: TextStyle(
                      fontSize: 12,
                      color: sheetCtx.textMuted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: suggestedTags.map((tag) {
                      final isAdded = tags.contains(tag);
                      return ActionChip(
                        label: Text(tag),
                        avatar: isAdded
                            ? Icon(
                                Icons.check,
                                size: 14,
                                color: sheetCtx.accentGreen,
                              )
                            : null,
                        backgroundColor: isAdded
                            ? (sheetCtx.isDark
                                ? sheetCtx.accentGreen.withValues(alpha: 0.18)
                                : AppColors.secondaryContainer
                                    .withValues(alpha: 0.5))
                            : sheetCtx.surfaceLowColor,
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isAdded
                              ? sheetCtx.accentGreen
                              : sheetCtx.textPrimary,
                        ),
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          onToggleTag(tag);
                          setSheetState(() {});
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: ctrl,
                          style: TextStyle(
                            fontSize: 14,
                            color: sheetCtx.textPrimary,
                          ),
                          decoration: InputDecoration(
                            hintText: '#ÖzelEtiket',
                            hintStyle: TextStyle(
                              fontSize: 13,
                              color: sheetCtx.textMuted,
                            ),
                            filled: true,
                            fillColor: sheetCtx.surfaceLowColor,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () {
                          final text = ctrl.text.trim();
                          if (text.isNotEmpty) {
                            onAddCustomTag(text);
                          }
                          Navigator.pop(ctx);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: sheetCtx.primaryButtonBg,
                          foregroundColor: sheetCtx.primaryButtonFg,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          elevation: 0,
                        ),
                        child: const Text('Ekle'),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    ).then((_) => ctrl.dispose());
  }

  static void showMoreSheet(
    BuildContext context, {
    required VoidCallback onDuplicate,
    required VoidCallback onFlagSuspicious,
    required VoidCallback onShare,
    required VoidCallback onDelete,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: context.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: sheetCtx.borderSubtle,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            _MoreOption(
              icon: Icons.content_copy_outlined,
              label: 'İşlemi Çoğalt',
              onTap: () {
                Navigator.pop(sheetCtx);
                onDuplicate();
              },
            ),
            _MoreOption(
              icon: Icons.flag_outlined,
              label: 'Şüpheli Olarak İşaretle',
              onTap: () {
                Navigator.pop(sheetCtx);
                onFlagSuspicious();
              },
            ),
            _MoreOption(
              icon: Icons.share_outlined,
              label: 'Makbuzu Paylaş / PDF İndir',
              onTap: () {
                Navigator.pop(sheetCtx);
                onShare();
              },
            ),
            Divider(
              color: sheetCtx.borderSubtle.withValues(alpha: 0.5),
              height: 20,
            ),
            _MoreOption(
              icon: Icons.delete_outline,
              label: 'İşlemi Sil',
              textColor: sheetCtx.accentRed,
              iconColor: sheetCtx.accentRed,
              onTap: () {
                Navigator.pop(sheetCtx);
                onDelete();
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ReceiptMetaRow extends StatelessWidget {
  final String label;
  final String value;
  final bool valueBold;
  final TextStyle? valueStyle;

  const _ReceiptMetaRow({
    required this.label,
    required this.value,
    this.valueBold = false,
    this.valueStyle,
  });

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
              fontSize: 12,
              color: context.textMuted,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
            style: valueStyle ??
                TextStyle(
                  fontSize: valueBold ? 13 : 12,
                  fontWeight: valueBold ? FontWeight.w700 : FontWeight.w400,
                  color: context.textPrimary,
                ),
          ),
        ),
      ],
    );
  }
}

class _MoreOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? textColor;
  final Color? iconColor;
  final VoidCallback onTap;

  const _MoreOption({
    required this.icon,
    required this.label,
    this.textColor,
    this.iconColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
          child: Row(
            children: [
              Icon(icon, size: 22, color: iconColor ?? context.textMuted),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: textColor ?? context.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
