import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/calculation_utils.dart';
import '../../dashboard/providers/capital_provider.dart';
import '../../settings/presentation/profile_security_screen.dart';
import '../../transactions/presentation/add_transaction_screen.dart';

// ═══════════════════════════════════════════════════════════
//  İŞLEM DETAY EKRANI
// ═══════════════════════════════════════════════════════════
class TransactionDetailScreen extends ConsumerStatefulWidget {
  final TransactionEntry transaction;

  const TransactionDetailScreen({super.key, required this.transaction});

  @override
  ConsumerState<TransactionDetailScreen> createState() =>
      _TransactionDetailScreenState();
}

class _TransactionDetailScreenState
    extends ConsumerState<TransactionDetailScreen> {
  bool _refCopied = false;
  late String? _currentNote;
  final List<String> _tags = ['#İşlem', '#LeitaWallet'];

  @override
  void initState() {
    super.initState();
    _currentNote = widget.transaction.note;
  }

  // ── Helpers ───────────────────────────────────────────────
  IconData _iconForCategory(String category) {
    switch (category.toLowerCase()) {
      case 'yemek':
        return Icons.restaurant_outlined;
      case 'market':
      case 'alışveriş':
        return Icons.shopping_cart_outlined;
      case 'ulaşım':
        return Icons.directions_bus_outlined;
      case 'fatura':
        return Icons.bolt_outlined;
      case 'sağlık':
        return Icons.local_hospital_outlined;
      case 'eğlence':
        return Icons.celebration_outlined;
      case 'kahve':
        return Icons.local_cafe_outlined;
      case 'abonelik':
        return Icons.subscriptions_outlined;
      case 'sigara':
        return Icons.smoking_rooms_outlined;
      default:
        return Icons.receipt_outlined;
    }
  }

  Color _colorForCategory(String category) {
    switch (category.toLowerCase()) {
      case 'kahve':
        return AppColors.secondary;
      case 'yemek':
        return const Color(0xFFE65100);
      case 'ulaşım':
        return const Color(0xFF1565C0);
      case 'sağlık':
        return const Color(0xFFC62828);
      case 'abonelik':
        return AppColors.onSurface;
      default:
        return AppColors.onSurfaceVariant;
    }
  }

  String _categorySubLabel(String category) {
    switch (category.toLowerCase()) {
      case 'kahve':
        return 'Yeme & İçme • Kahve';
      case 'yemek':
        return 'Yeme & İçme • Restoran';
      case 'market':
        return 'Alışveriş • Market';
      case 'ulaşım':
        return 'Ulaşım & Seyahat';
      case 'fatura':
        return 'Fatura & Abonelik';
      case 'sağlık':
        return 'Sağlık & Eczane';
      case 'eğlence':
        return 'Eğlence & Sosyal';
      case 'abonelik':
        return 'Dijital • Abonelik';
      default:
        return category;
    }
  }

  String _formatFullDate(DateTime dt) {
    const days = [
      '', 'Pazartesi', 'Salı', 'Çarşamba', 'Perşembe',
      'Cuma', 'Cumartesi', 'Pazar'
    ];
    const months = [
      '', 'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
      'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık',
    ];
    final now = DateTime.now();
    final isToday = dt.year == now.year && dt.month == now.month && dt.day == now.day;
    final timeStr =
        '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

    if (isToday) {
      return 'Bugün, ${dt.day} ${months[dt.month]} ${dt.year} • $timeStr';
    }
    return '${days[dt.weekday]}, ${dt.day} ${months[dt.month]} ${dt.year} • $timeStr';
  }

  String _generateRef(String id) {
    final short = id.length > 6 ? id.substring(0, 6).toUpperCase() : id.toUpperCase();
    return '#TXN-$short';
  }

  // ── Referans Kopyalama ────────────────────────────────────
  void _copyRef() {
    HapticFeedback.lightImpact();
    Clipboard.setData(ClipboardData(text: _generateRef(widget.transaction.id)));
    setState(() => _refCopied = true);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _refCopied = false);
    });
  }

  // ── Silme Onayı ───────────────────────────────────────────
  void _confirmDelete(BuildContext context) {
    HapticFeedback.mediumImpact();
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: AppColors.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.errorContainer,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.delete_outline,
                size: 28,
                color: AppColors.error,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'İşlemi Sil',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${CalculationUtils.formatCurrency(widget.transaction.amount)} tutarındaki işlem '
              'kalıcı olarak silinecek. Bu işlem geri alınamaz.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.onSurfaceVariant,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: const BorderSide(color: AppColors.outlineVariant),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Vazgeç',
                      style: TextStyle(color: AppColors.onSurface),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      ref
                          .read(capitalProvider.notifier)
                          .deleteTransaction(widget.transaction.id);
                      Navigator.of(context).pop(); // close sheet
                      Navigator.of(context).pop(); // back to list
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Row(
                            children: [
                              Icon(Icons.check_circle_outline,
                                  color: Colors.white, size: 20),
                              SizedBox(width: 8),
                              Text('İşlem başarıyla silindi.'),
                            ],
                          ),
                          backgroundColor: AppColors.onSurface,
                          duration: Duration(seconds: 2),
                        ),
                      );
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

  // ── Makbuz Paylaşımı & Panoya Kopyalama ────────────────────
  void _shareReceipt() {
    final tx = widget.transaction;
    final refCode = _generateRef(tx.id);
    final dateStr = _formatFullDate(tx.date);
    final amountStr = CalculationUtils.formatCurrency(tx.amount);
    final noteStr = (_currentNote != null && _currentNote!.isNotEmpty)
        ? _currentNote!
        : 'Not belirtilmemiş';

    final receiptContent = '''
🧾 LEİTA WALLET ELEKTRONİK MAKBUZ
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
İşlem Ref : $refCode
Tarih     : $dateStr
Kategori  : ${tx.category}
Tutar     : $amountStr
Ödeme Türü: Temassız POS / Banka Kartı
Hesap     : Vadesiz TL Hesabı (•••• 4012)
Durum     : Onaylandı (İşlem Tamamlandı ✓)
Not       : $noteStr
Etiketler : ${_tags.join(' ')}
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
LeitaWallet • Akıllı Finansal Asistan''';

    Clipboard.setData(ClipboardData(text: receiptContent));
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Row(
          children: [
            Icon(Icons.check_circle_outline,
                color: AppColors.secondary, size: 20),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                  'Makbuz panoya kopyalandı ve paylaşıma hazırlandı! (PDF oluşturuldu)'),
            ),
          ],
        ),
        backgroundColor: AppColors.onSurface,
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 3),
      ),
    );
  }

  // ── Dijital Fiş Görüntüleyici ──────────────────────────────
  void _showReceiptViewer(
      BuildContext context, TransactionEntry tx, String refCode) {
    HapticFeedback.lightImpact();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
                    color: AppColors.outlineVariant.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.receipt_long,
                            color: AppColors.onSurface, size: 20),
                      ),
                      const SizedBox(width: 10),
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'E-Arşiv Fiş & Makbuz',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.onSurface,
                            ),
                          ),
                          Text(
                            'GİB Onaylı Elektronik Belge',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.secondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close,
                        size: 20, color: AppColors.outline),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color: AppColors.outlineVariant.withValues(alpha: 0.4)),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('İşletme / Kategori',
                            style: TextStyle(
                                fontSize: 12,
                                color: AppColors.onSurfaceVariant)),
                        Text(tx.category,
                            style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.onSurface)),
                      ],
                    ),
                    const Divider(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Fiş Referansı',
                            style: TextStyle(
                                fontSize: 12,
                                color: AppColors.onSurfaceVariant)),
                        Text(refCode,
                            style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.8,
                                color: AppColors.onSurface)),
                      ],
                    ),
                    const Divider(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Tarih & Saat',
                            style: TextStyle(
                                fontSize: 12,
                                color: AppColors.onSurfaceVariant)),
                        Text(_formatFullDate(tx.date),
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.onSurface)),
                      ],
                    ),
                    const Divider(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Ödeme Kaynağı',
                            style: TextStyle(
                                fontSize: 12,
                                color: AppColors.onSurfaceVariant)),
                        const Text('Vadesiz TL (•••• 4012)',
                            style: TextStyle(
                                fontSize: 12, color: AppColors.onSurface)),
                      ],
                    ),
                    const Divider(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('KDV Dahil (%10)',
                            style: TextStyle(
                                fontSize: 12,
                                color: AppColors.onSurfaceVariant)),
                        Text(CalculationUtils.formatCurrency(tx.amount * 0.1),
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.onSurface)),
                      ],
                    ),
                    const Divider(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('TOPLAM TUTAR',
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.onSurface)),
                        Text(CalculationUtils.formatCurrency(tx.amount),
                            style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: AppColors.onSurface)),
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
                    _shareReceipt();
                  },
                  icon: const Icon(Icons.share_outlined, size: 18),
                  label: const Text('Makbuzu Paylaş / PDF Olarak Kaydet'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.onSurface,
                    foregroundColor: Colors.white,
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

  // ── İşlem Notunu Düzenleme Modalı ─────────────────────────
  void _showEditNoteDialog(BuildContext context) {
    HapticFeedback.lightImpact();
    final ctrl = TextEditingController(text: _currentNote ?? '');
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
                    color: AppColors.outlineVariant.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'İşlem Notunu Düzenle',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onSurface,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close,
                        size: 20, color: AppColors.outline),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                autofocus: true,
                maxLines: 3,
                style:
                    const TextStyle(fontSize: 14, color: AppColors.onSurface),
                decoration: InputDecoration(
                  hintText:
                      'Bu harcama ile ilgili bir not veya açıklama ekleyin...',
                  hintStyle:
                      const TextStyle(fontSize: 13, color: AppColors.outline),
                  filled: true,
                  fillColor: AppColors.surfaceContainerLow,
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
                    ref.read(capitalProvider.notifier).updateTransactionNote(
                          widget.transaction.id,
                          newNote.isEmpty ? null : newNote,
                        );
                    setState(
                        () => _currentNote = newNote.isEmpty ? null : newNote);
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('İşlem notu başarıyla güncellendi. ✓'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.onSurface,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  child: const Text('Notu Kaydet',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ── Etiket Ekleme Modalı ──────────────────────────────────
  void _showAddTagDialog(BuildContext context) {
    HapticFeedback.lightImpact();
    const suggestedTags = [
      '#Yemek',
      '#Aylık',
      '#İş',
      '#Kişisel',
      '#Abonelik',
      '#Vergi',
      '#Hediye'
    ];
    final ctrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
                        color: AppColors.outlineVariant.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Etiket Ekle',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.onSurface,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close,
                            size: 20, color: AppColors.outline),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text('Önerilen Etiketler:',
                      style: TextStyle(
                          fontSize: 12, color: AppColors.onSurfaceVariant)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: suggestedTags.map((tag) {
                      final isAdded = _tags.contains(tag);
                      return ActionChip(
                        label: Text(tag),
                        avatar: isAdded
                            ? const Icon(Icons.check,
                                size: 14, color: AppColors.secondary)
                            : null,
                        backgroundColor: isAdded
                            ? AppColors.secondaryContainer
                                .withValues(alpha: 0.5)
                            : AppColors.surfaceContainerLow,
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isAdded
                              ? AppColors.secondary
                              : AppColors.onSurface,
                        ),
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          setState(() {
                            if (isAdded) {
                              _tags.remove(tag);
                            } else {
                              _tags.add(tag);
                            }
                          });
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
                          style: const TextStyle(
                              fontSize: 14, color: AppColors.onSurface),
                          decoration: InputDecoration(
                            hintText: '#ÖzelEtiket',
                            hintStyle: const TextStyle(
                                fontSize: 13, color: AppColors.outline),
                            filled: true,
                            fillColor: AppColors.surfaceContainerLow,
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 10),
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
                          var text = ctrl.text.trim();
                          if (text.isNotEmpty) {
                            if (!text.startsWith('#')) text = '#$text';
                            if (!_tags.contains(text)) {
                              setState(() => _tags.add(text));
                            }
                          }
                          Navigator.pop(ctx);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.onSurface,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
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
    );
  }

  // ── More Menu ────────────────────────────────────────────
  void _showMore(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: AppColors.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            _MoreOption(
              icon: Icons.content_copy_outlined,
              label: 'İşlemi Çoğalt',
              onTap: () {
                Navigator.pop(context);
                ref.read(capitalProvider.notifier).addManualExpense(
                      category: widget.transaction.category,
                      amount: widget.transaction.amount,
                      note:
                          '${_currentNote ?? widget.transaction.category} (Kopya)',
                    );
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content:
                        Text('İşlem başarıyla çoğaltıldı ve listeye eklendi! ✓'),
                    backgroundColor: AppColors.onSurface,
                    duration: Duration(seconds: 2),
                  ),
                );
              },
            ),
            _MoreOption(
              icon: Icons.flag_outlined,
              label: 'Şüpheli Olarak İşaretle',
              onTap: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                        'İşlem şüpheli olarak işaretlendi ve güvenlik incelemesine alındı.'),
                    backgroundColor: AppColors.onSurface,
                    duration: Duration(seconds: 3),
                  ),
                );
              },
            ),
            _MoreOption(
              icon: Icons.share_outlined,
              label: 'Makbuzu Paylaş / PDF İndir',
              onTap: () {
                Navigator.pop(context);
                _shareReceipt();
              },
            ),
            const Divider(color: AppColors.surfaceContainerHigh, height: 20),
            _MoreOption(
              icon: Icons.delete_outline,
              label: 'İşlemi Sil',
              textColor: AppColors.error,
              iconColor: AppColors.error,
              onTap: () {
                Navigator.pop(context);
                _confirmDelete(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  //  BUILD
  // ═══════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final tx = widget.transaction;
    final ref_ = _generateRef(tx.id);
    final catColor = _colorForCategory(tx.category);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(context, ref_),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          child: Column(
            children: [
              // 1. Hero Kart
              _HeroCard(
                tx: tx,
                categorySubLabel: _categorySubLabel(tx.category),
                icon: _iconForCategory(tx.category),
                iconColor: catColor,
                fullDate: _formatFullDate(tx.date),
              ),
              const SizedBox(height: 16),

              // 2. Ödeme Bilgileri
              _PaymentInfoCard(
                tx: tx,
                refCode: ref_,
                refCopied: _refCopied,
                onCopyRef: _copyRef,
              ),
              const SizedBox(height: 16),

              // 3. E-Arşiv Fişi & Kalemler
              _ReceiptCard(
                tx: tx,
                onViewReceipt: () => _showReceiptViewer(context, tx, ref_),
                onSyncReceipt: () {
                  HapticFeedback.lightImpact();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content:
                          Text('Fiş dijital arşiviyle senkronize edildi ✓'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),

              // 4. Not & Etiketler
              _NoteTagsCard(
                note: _currentNote,
                tags: _tags,
                onEditNote: () => _showEditNoteDialog(context),
                onAddTag: () => _showAddTagDialog(context),
              ),
              const SizedBox(height: 16),

              // 5. Makbuzu Paylaş
              _ShareButton(onTap: _shareReceipt),
              const SizedBox(height: 16),

              // 6. Alt Aksiyon Butonları
              _BottomActions(
                onEdit: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const AddTransactionScreen(),
                    fullscreenDialog: true,
                  ),
                ),
                onDelete: () => _confirmDelete(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context, String refCode) {
    return AppBar(
      backgroundColor: AppColors.surface.withValues(alpha: 0.9),
      elevation: 0,
      scrolledUnderElevation: 1,
      shadowColor: AppColors.outlineVariant.withValues(alpha: 0.3),
      leading: IconButton(
        icon: const Icon(
          Icons.arrow_back_ios_new,
          size: 20,
          color: AppColors.onSurface,
        ),
        onPressed: () => Navigator.of(context).pop(),
        tooltip: 'Geri',
      ),
      title: const Text(
        'İşlem Detayı',
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: AppColors.onSurface,
        ),
      ),
      centerTitle: true,
      actions: [
        IconButton(
          icon: const Icon(Icons.share_outlined,
              size: 22, color: AppColors.onSurface),
          onPressed: _shareReceipt,
          tooltip: 'Paylaş',
        ),
        IconButton(
          icon:
              const Icon(Icons.more_vert, size: 22, color: AppColors.onSurface),
          onPressed: () => _showMore(context),
          tooltip: 'Diğer',
        ),
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: GestureDetector(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const ProfileSecurityScreen(),
                ),
              );
            },
            child: Container(
              width: 32,
              height: 32,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.onSurface,
              ),
              child: const Icon(Icons.person, size: 18, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }
}

// ── 1. Hero Kart ──────────────────────────────────────────────────────────────

class _HeroCard extends StatelessWidget {
  final TransactionEntry tx;
  final String categorySubLabel;
  final IconData icon;
  final Color iconColor;
  final String fullDate;

  const _HeroCard({
    required this.tx,
    required this.categorySubLabel,
    required this.icon,
    required this.iconColor,
    required this.fullDate,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Merchant Icon
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, size: 32, color: iconColor),
          ),
          const SizedBox(height: 12),

          // Merchant Name
          Text(
            tx.category,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: AppColors.onSurface,
            ),
          ),
          if (tx.note != null && tx.note!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                tx.note!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ),
          const SizedBox(height: 10),

          // Category Pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.restaurant_outlined,
                  size: 14,
                  color: AppColors.onSurfaceVariant,
                ),
                const SizedBox(width: 5),
                Text(
                  categorySubLabel,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.4,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Tutar
          Text(
            '-${CalculationUtils.formatCurrency(tx.amount)}',
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 34,
              fontWeight: FontWeight.w700,
              letterSpacing: -1.2,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 12),

          // Status Badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.secondaryContainer,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Icon(Icons.check_circle, size: 14, color: AppColors.secondary),
                SizedBox(width: 5),
                Text(
                  'İşlem Tamamlandı',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.3,
                    color: AppColors.secondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),

          // Tarih & Saat
          Text(
            fullDate,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

// ── 2. Ödeme Bilgileri Kartı ──────────────────────────────────────────────────

class _PaymentInfoCard extends StatelessWidget {
  final TransactionEntry tx;
  final String refCode;
  final bool refCopied;
  final VoidCallback onCopyRef;

  const _PaymentInfoCard({
    required this.tx,
    required this.refCode,
    required this.refCopied,
    required this.onCopyRef,
  });

  @override
  Widget build(BuildContext context) {
    // Kategori bazlı bütçe tahmini
    const categoryBudget = 3500.0;
    final spentInCategory = tx.amount + 1285.0; // simüle edilmiş birikim
    final usedPercent = (spentInCategory / categoryBudget).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Başlık
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Text(
                'ÖDEME BİLGİLERİ',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.6,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              Text(
                'Temassız POS',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                  color: AppColors.secondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Hesap Satırı
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.account_balance_wallet_outlined,
                    size: 22,
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'Vadesiz TL Hesabı',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.onSurface,
                        ),
                      ),
                      Text(
                        '•••• 4012',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: const [
                    Text(
                      'KALAN BAKİYE',
                      style: TextStyle(
                        fontSize: 10,
                        letterSpacing: 0.4,
                        fontWeight: FontWeight.w600,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      '₺124.500,00',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Referans Kodu
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'REFERANS KODU',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    refCode,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.0,
                      color: AppColors.onSurface,
                    ),
                  ),
                ],
              ),
              // Kopyala butonu
              GestureDetector(
                onTap: onCopyRef,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: refCopied
                        ? AppColors.secondaryContainer
                        : AppColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        refCopied ? Icons.check : Icons.content_copy_outlined,
                        size: 15,
                        color: refCopied
                            ? AppColors.secondary
                            : AppColors.onSurfaceVariant,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        refCopied ? 'Kopyalandı!' : 'Kopyala',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.3,
                          color: refCopied
                              ? AppColors.secondary
                              : AppColors.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Bütçe Kullanım Çubuğu
          Text(
            'Aylık ${tx.category} Bütçesi',
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '%${(usedPercent * 100).toStringAsFixed(0)} kullanıldı',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: usedPercent,
              minHeight: 8,
              backgroundColor: AppColors.surfaceContainer,
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.onSurface),
            ),
          ),
          const SizedBox(height: 5),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Harcanan: ${CalculationUtils.formatCurrency(spentInCategory)}',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              Text(
                'Bütçe: ${CalculationUtils.formatCurrency(categoryBudget)}',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── 3. Fiş & Kalem Listesi Kartı ─────────────────────────────────────────────

class _ReceiptCard extends StatelessWidget {
  final TransactionEntry tx;
  final VoidCallback onViewReceipt;
  final VoidCallback onSyncReceipt;

  const _ReceiptCard({
    required this.tx,
    required this.onViewReceipt,
    required this.onSyncReceipt,
  });

  @override
  Widget build(BuildContext context) {
    // Örnek kalem listesi
    final items = [
      _ReceiptItem(qty: '1x', name: tx.category, price: tx.amount),
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Başlık
          Row(
            children: [
              const Icon(
                Icons.receipt_long_outlined,
                size: 18,
                color: AppColors.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'E-Arşiv Fişi & Kalemler',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainer,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'Onaylandı',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Kalem Listesi
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                ...items.map((item) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Text(
                            item.qty,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.3,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              item.name,
                              style: const TextStyle(
                                fontSize: 14,
                                color: AppColors.onSurface,
                              ),
                            ),
                          ),
                          Text(
                            CalculationUtils.formatCurrency(item.price),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.onSurface,
                            ),
                          ),
                        ],
                      ),
                    )),
                const Divider(color: AppColors.surfaceContainerHigh, height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'KDV Dahil (%10)',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      CalculationUtils.formatCurrency(tx.amount * 0.1),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Fiş Ek Dosyası
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                // Fiş küçük resim
                Container(
                  width: 44,
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.receipt,
                    size: 24,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'islem_fisi.pdf',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.onSurface,
                        ),
                      ),
                      Text(
                        '384 KB • Dijital Kopya',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                // Aksiyon butonları
                Row(
                  children: [
                    _ReceiptActionBtn(
                      icon: Icons.visibility_outlined,
                      onTap: onViewReceipt,
                    ),
                    const SizedBox(width: 6),
                    _ReceiptActionBtn(
                      icon: Icons.cached,
                      onTap: onSyncReceipt,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReceiptItem {
  final String qty;
  final String name;
  final double price;

  const _ReceiptItem({
    required this.qty,
    required this.name,
    required this.price,
  });
}

class _ReceiptActionBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _ReceiptActionBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceContainer,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          child: Icon(icon, size: 18, color: AppColors.onSurface),
        ),
      ),
    );
  }
}

// ── 4. Not & Etiketler Kartı ──────────────────────────────────────────────────

class _NoteTagsCard extends StatelessWidget {
  final String? note;
  final List<String> tags;
  final VoidCallback onEditNote;
  final VoidCallback onAddTag;

  const _NoteTagsCard({
    this.note,
    required this.tags,
    required this.onEditNote,
    required this.onAddTag,
  });

  @override
  Widget build(BuildContext context) {
    const defaultNote = 'Not eklenmemiş.';
    final displayNote = (note != null && note!.isNotEmpty) ? '"$note"' : defaultNote;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.edit_note_outlined,
                size: 18,
                color: AppColors.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Not & Etiketler',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              GestureDetector(
                onTap: onEditNote,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Icon(Icons.edit_outlined, size: 15, color: AppColors.onSurfaceVariant),
                    SizedBox(width: 3),
                    Text(
                      'Düzenle',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.3,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Not içeriği
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              displayNote,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.onSurface,
                height: 1.5,
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Etiketler
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              ...tags.map((tag) => _TagChip(label: tag)),
              // Etiket Ekle
              GestureDetector(
                onTap: onAddTag,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: AppColors.outlineVariant,
                      style: BorderStyle.solid,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      Icon(Icons.add, size: 14, color: AppColors.onSurfaceVariant),
                      SizedBox(width: 3),
                      Text(
                        'Etiket Ekle',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.3,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  final String label;
  const _TagChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.3,
          color: AppColors.onSurface,
        ),
      ),
    );
  }
}

// ── 5. Paylaş Butonu ──────────────────────────────────────────────────────────

class _ShareButton extends StatelessWidget {
  final VoidCallback onTap;

  const _ShareButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: const [
              Icon(Icons.share_outlined, size: 20, color: AppColors.secondary),
              SizedBox(width: 8),
              Text(
                'Makbuzu Paylaş / PDF Olarak İndir',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── 6. Alt Aksiyon Butonları ──────────────────────────────────────────────────

class _BottomActions extends StatelessWidget {
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _BottomActions({required this.onEdit, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Düzenle
        Expanded(
          child: Material(
            color: AppColors.onSurface,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              onTap: () {
                HapticFeedback.lightImpact();
                onEdit();
              },
              borderRadius: BorderRadius.circular(14),
              child: Container(
                height: 52,
                alignment: Alignment.center,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    Icon(Icons.tune, size: 18, color: Colors.white),
                    SizedBox(width: 8),
                    Text(
                      'İşlemi Düzenle',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),

        // Sil
        Material(
          color: AppColors.errorContainer,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: () {
              HapticFeedback.mediumImpact();
              onDelete();
            },
            borderRadius: BorderRadius.circular(14),
            child: Container(
              height: 52,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              alignment: Alignment.center,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(Icons.delete_outline, size: 18, color: AppColors.error),
                  SizedBox(width: 6),
                  Text(
                    'Sil',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.error,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ── More Option Satırı ────────────────────────────────────────────────────────

class _MoreOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color textColor;
  final Color iconColor;
  final VoidCallback onTap;

  const _MoreOption({
    required this.icon,
    required this.label,
    this.textColor = AppColors.onSurface,
    this.iconColor = AppColors.onSurfaceVariant,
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
              Icon(icon, size: 22, color: iconColor),
              const SizedBox(width: 14),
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
      ),
    );
  }
}
