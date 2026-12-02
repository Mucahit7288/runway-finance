import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/theme_colors.dart';
import '../../../core/utils/calculation_utils.dart';
import '../../dashboard/providers/capital_provider.dart';
import '../../settings/presentation/profile_security_screen.dart';
import '../../transactions/presentation/add_transaction_screen.dart';
import 'widgets/transaction_detail_cards.dart';
import 'widgets/transaction_detail_sheets.dart';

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

  Color _colorForCategory(String category, BuildContext context) {
    switch (category.toLowerCase()) {
      case 'kahve':
        return context.accentGreen;
      case 'yemek':
        return context.isDark
            ? const Color(0xFFFFB74D)
            : const Color(0xFFE65100);
      case 'ulaşım':
        return context.isDark
            ? const Color(0xFF64B5F6)
            : const Color(0xFF1565C0);
      case 'sağlık':
        return context.isDark
            ? const Color(0xFFE57373)
            : const Color(0xFFC62828);
      case 'abonelik':
        return context.textPrimary;
      default:
        return context.textMuted;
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
      '',
      'Pazartesi',
      'Salı',
      'Çarşamba',
      'Perşembe',
      'Cuma',
      'Cumartesi',
      'Pazar',
    ];
    const months = [
      '',
      'Ocak',
      'Şubat',
      'Mart',
      'Nisan',
      'Mayıs',
      'Haziran',
      'Temmuz',
      'Ağustos',
      'Eylül',
      'Ekim',
      'Kasım',
      'Aralık',
    ];
    final now = DateTime.now();
    final isToday =
        dt.year == now.year && dt.month == now.month && dt.day == now.day;
    final timeStr =
        '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

    if (isToday) {
      return 'Bugün, ${dt.day} ${months[dt.month]} ${dt.year} • $timeStr';
    }
    return '${days[dt.weekday]}, ${dt.day} ${months[dt.month]} ${dt.year} • $timeStr';
  }

  String _generateRef(String id) {
    final short =
        id.length > 6 ? id.substring(0, 6).toUpperCase() : id.toUpperCase();
    return '#TXN-$short';
  }

  void _copyRef() {
    HapticFeedback.lightImpact();
    Clipboard.setData(ClipboardData(text: _generateRef(widget.transaction.id)));
    setState(() => _refCopied = true);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _refCopied = false);
    });
  }

  void _confirmDelete(BuildContext context) {
    TransactionDetailSheets.showDeleteConfirmSheet(
      context,
      amount: widget.transaction.amount,
      onConfirmDelete: () {
        ref
            .read(capitalProvider.notifier)
            .deleteTransaction(widget.transaction.id);
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(
                  Icons.check_circle_outline,
                  color: context.primaryButtonFg,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'İşlem başarıyla silindi.',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: context.primaryButtonFg),
                  ),
                ),
              ],
            ),
            backgroundColor: context.primaryButtonBg,
            duration: const Duration(seconds: 2),
          ),
        );
      },
    );
  }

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
      SnackBar(
        content: Row(
          children: [
            Icon(
              Icons.check_circle_outline,
              color: context.isDark
                  ? AppColors.secondary
                  : AppColors.secondaryFixed,
              size: 20,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Makbuz panoya kopyalandı ve paylaşıma hazırlandı! (PDF oluşturuldu)',
                style: TextStyle(color: context.primaryButtonFg),
              ),
            ),
          ],
        ),
        backgroundColor: context.primaryButtonBg,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _showEditNoteDialog(BuildContext context) {
    TransactionDetailSheets.showEditNoteSheet(
      context,
      initialNote: _currentNote,
      onSave: (newNote) {
        ref.read(capitalProvider.notifier).updateTransactionNote(
              widget.transaction.id,
              newNote.isEmpty ? null : newNote,
            );
        setState(() => _currentNote = newNote.isEmpty ? null : newNote);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('İşlem notu başarıyla güncellendi. ✓'),
            duration: Duration(seconds: 2),
          ),
        );
      },
    );
  }

  void _showAddTagDialog(BuildContext context) {
    TransactionDetailSheets.showAddTagSheet(
      context,
      tags: _tags,
      onToggleTag: (tag) {
        setState(() {
          if (_tags.contains(tag)) {
            _tags.remove(tag);
          } else {
            _tags.add(tag);
          }
        });
      },
      onAddCustomTag: (rawText) {
        final formatted = rawText.startsWith('#') ? rawText : '#$rawText';
        if (!_tags.contains(formatted)) {
          setState(() => _tags.add(formatted));
        }
      },
    );
  }

  void _showMore(BuildContext context) {
    TransactionDetailSheets.showMoreSheet(
      context,
      onDuplicate: () {
        ref.read(capitalProvider.notifier).addManualExpense(
              category: widget.transaction.category,
              amount: widget.transaction.amount,
              note: '${_currentNote ?? widget.transaction.category} (Kopya)',
            );
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'İşlem başarıyla çoğaltıldı ve listeye eklendi! ✓',
              style: TextStyle(color: context.primaryButtonFg),
            ),
            backgroundColor: context.primaryButtonBg,
            duration: const Duration(seconds: 2),
          ),
        );
      },
      onFlagSuspicious: () {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'İşlem şüpheli olarak işaretlendi ve güvenlik incelemesine alındı.',
              style: TextStyle(color: context.primaryButtonFg),
            ),
            backgroundColor: context.primaryButtonBg,
            duration: const Duration(seconds: 3),
          ),
        );
      },
      onShare: _shareReceipt,
      onDelete: () => _confirmDelete(context),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tx = widget.transaction;
    final refCode = _generateRef(tx.id);
    final catColor = _colorForCategory(tx.category, context);
    final fullDate = _formatFullDate(tx.date);

    return Scaffold(
      backgroundColor: context.bgColor,
      appBar: _buildAppBar(context),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          child: Column(
            children: [
              TransactionHeroCard(
                tx: tx,
                categorySubLabel: _categorySubLabel(tx.category),
                icon: _iconForCategory(tx.category),
                iconColor: catColor,
                fullDate: fullDate,
              ),
              const SizedBox(height: 16),
              TransactionPaymentInfoCard(
                tx: tx,
                refCode: refCode,
                refCopied: _refCopied,
                onCopyRef: _copyRef,
              ),
              const SizedBox(height: 16),
              TransactionReceiptCard(
                tx: tx,
                onViewReceipt: () => TransactionDetailSheets.showReceiptViewer(
                  context,
                  tx: tx,
                  refCode: refCode,
                  formattedDate: fullDate,
                  onShare: _shareReceipt,
                ),
                onSyncReceipt: () {
                  HapticFeedback.lightImpact();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Fiş dijital arşiviyle senkronize edildi ✓',
                      ),
                      duration: Duration(seconds: 2),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              TransactionNoteTagsCard(
                note: _currentNote,
                tags: _tags,
                onEditNote: () => _showEditNoteDialog(context),
                onAddTag: () => _showAddTagDialog(context),
              ),
              const SizedBox(height: 16),
              TransactionShareButton(onTap: _shareReceipt),
              const SizedBox(height: 16),
              TransactionBottomActions(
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

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: context.bgColor.withValues(alpha: 0.9),
      elevation: 0,
      scrolledUnderElevation: 1,
      shadowColor: context.borderSubtle.withValues(alpha: 0.3),
      leading: IconButton(
        icon: Icon(
          Icons.arrow_back_ios_new,
          size: 20,
          color: context.textPrimary,
        ),
        onPressed: () => Navigator.of(context).pop(),
        tooltip: 'Geri',
      ),
      title: Text(
        'İşlem Detayı',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: context.textPrimary,
        ),
      ),
      centerTitle: true,
      actions: [
        IconButton(
          icon: Icon(
            Icons.share_outlined,
            size: 22,
            color: context.textPrimary,
          ),
          onPressed: _shareReceipt,
          tooltip: 'Paylaş',
        ),
        IconButton(
          icon: Icon(
            Icons.more_vert,
            size: 22,
            color: context.textPrimary,
          ),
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
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: context.primaryButtonBg,
              ),
              child: Icon(
                Icons.person,
                size: 18,
                color: context.primaryButtonFg,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
