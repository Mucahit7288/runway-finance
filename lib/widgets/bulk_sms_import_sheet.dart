import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/app_colors.dart';
import '../core/theme/theme_colors.dart';
import '../core/utils/calculation_utils.dart';
import '../features/dashboard/providers/capital_provider.dart';
import '../features/transactions/providers/account_provider.dart';
import '../services/bulk_sms_import_service.dart';

/// Birden fazla banka SMS'ini veya kopyalanmış ekstre satırını toplu içe aktarma alt paneli.
class BulkSmsImportSheet extends ConsumerStatefulWidget {
  const BulkSmsImportSheet({super.key});

  static Future<void> show(BuildContext context) {
    HapticFeedback.selectionClick();
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (modalCtx) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(modalCtx).height * 0.9,
        ),
        child: const BulkSmsImportSheet(),
      ),
    );
  }

  @override
  ConsumerState<BulkSmsImportSheet> createState() => _BulkSmsImportSheetState();
}

class _BulkSmsImportSheetState extends ConsumerState<BulkSmsImportSheet> {
  final TextEditingController _controller = TextEditingController();
  List<BulkParsedEntry> _entries = const [];
  bool _hasAnalyzed = false;
  bool _isAnalyzing = false;
  bool _isImporting = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _pasteFromClipboard() async {
    if (_isAnalyzing || _isImporting) return;
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      final clipText = data?.text?.trim() ?? '';
      if (!mounted) return;
      if (clipText.isEmpty) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(
            content: Text('Panoda yapıştırılacak metin bulunamadı.'),
          ),
        );
        return;
      }
      _controller.text = clipText;
      _controller.selection = TextSelection.collapsed(offset: clipText.length);
      await _analyzeText();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(
          content: Text('Pano içeriği okunamadı.'),
        ),
      );
    }
  }

  Future<void> _analyzeText() async {
    if (_isAnalyzing || _isImporting) return;
    setState(() {
      _isAnalyzing = true;
    });
    try {
      final parsed = await BulkSmsImportService.instance.parseBulkText(
        _controller.text,
      );
      if (!mounted) return;
      setState(() {
        _entries = parsed;
        _hasAnalyzed = true;
        _isAnalyzing = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _entries = const [];
        _hasAnalyzed = true;
        _isAnalyzing = false;
      });
    }
  }

  AccountItem? _findBestMatchingAccount(
    List<AccountItem> accounts,
    String bankName,
  ) {
    if (accounts.isEmpty) return null;
    final normalizedBank = bankName.trim().toLowerCase();
    if (normalizedBank.isNotEmpty && normalizedBank != 'banka') {
      final matched = accounts.cast<AccountItem?>().firstWhere(
        (a) {
          if (a == null) return false;
          final accName = a.name.toLowerCase();
          return accName.contains(normalizedBank) ||
              normalizedBank.contains(accName);
        },
        orElse: () => null,
      );
      if (matched != null) return matched;
    }
    return accounts.first;
  }

  Future<void> _importSelected() async {
    final selectedEntries = _entries.where((e) => e.selected).toList();
    if (selectedEntries.isEmpty || _isImporting) return;

    final navigator = Navigator.maybeOf(context);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final capitalNotifier = ref.read(capitalProvider.notifier);
    final accountsNotifier = ref.read(accountsProvider.notifier);

    setState(() {
      _isImporting = true;
    });

    try {
      var accounts = ref.read(accountsProvider);
      if (accounts.isEmpty) {
        await accountsNotifier.loadAccounts();
        if (mounted) {
          accounts = ref.read(accountsProvider);
        }
      }

      var importedCount = 0;
      for (final entry in selectedEntries) {
        final matchedAccount = _findBestMatchingAccount(
          accounts,
          entry.bankName,
        );

        if (entry.isIncome || entry.isRefund) {
          await capitalNotifier.addCapitalInflow(entry.amount);
          if (matchedAccount != null) {
            await accountsNotifier.refundToAccount(
              matchedAccount.id,
              entry.amount,
            );
          }
        } else {
          await capitalNotifier.addManualExpense(
            category: entry.category,
            amount: entry.amount,
            note:
                '${entry.bankName} - ${entry.merchant} (Toplu İçe Aktarım)',
          );
          if (matchedAccount != null) {
            await accountsNotifier.deductFromAccount(
              matchedAccount.id,
              entry.amount,
            );
          }
        }
        importedCount++;
      }

      if (!mounted) return;
      setState(() {
        _isImporting = false;
      });
      if (navigator != null && navigator.canPop()) {
        navigator.pop();
      }
      messenger?.showSnackBar(
        SnackBar(
          content: Text('$importedCount işlem başarıyla içe aktarıldı'),
          backgroundColor: AppColors.secondary,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isImporting = false;
      });
      messenger?.showSnackBar(
        const SnackBar(
          content: Text('İşlemler içe aktarılırken bir hata oluştu.'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  void _toggleAll(bool selectAll) {
    setState(() {
      _entries = _entries
          .map((e) => e.copyWith(selected: selectAll))
          .toList(growable: false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final selectedCount = _entries.where((e) => e.selected).length;
    final allSelected =
        _entries.isNotEmpty && selectedCount == _entries.length;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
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
              const SizedBox(height: 14),
              Text(
                'Toplu SMS / Ekstre İçe Aktar',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: context.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Birden fazla banka SMS\'i veya ekstre satırını yapıştırıp seçerek tek seferde kaydedin.',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  color: context.textMuted,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _controller,
                minLines: 4,
                maxLines: 6,
                style: TextStyle(
                  fontSize: 13,
                  color: context.textPrimary,
                ),
                decoration: InputDecoration(
                  hintText:
                      'Birden fazla banka SMS\'i veya ekstre satırını buraya yapıştırın...',
                  hintStyle: TextStyle(
                    fontSize: 12,
                    color: context.textMuted,
                  ),
                  filled: true,
                  fillColor: context.surfaceLowColor,
                  contentPadding: const EdgeInsets.all(12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: context.borderSubtle),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: context.borderSubtle),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                      color: context.accentPrimary,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        foregroundColor: context.textPrimary,
                        side: BorderSide(color: context.borderSubtle),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed:
                          (_isAnalyzing || _isImporting) ? null : _pasteFromClipboard,
                      icon: const Icon(Icons.content_paste_rounded, size: 18),
                      label: const Text(
                        'Panodan Yapıştır',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        backgroundColor: context.accentPrimary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed:
                          (_isAnalyzing || _isImporting) ? null : _analyzeText,
                      icon: _isAnalyzing
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.auto_awesome_rounded, size: 18),
                      label: const Text(
                        'Analiz Et',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
              if (_hasAnalyzed) ...[
                const SizedBox(height: 14),
                if (_entries.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: context.surfaceLowColor,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: context.borderSubtle),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          size: 20,
                          color: context.textMuted,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Eşleşen finansal işlem bulunamadı. Örnek: Migros 450,00 TL harcama.',
                            style: TextStyle(
                              fontSize: 13,
                              color: context.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          '${_entries.length} işlem bulundu',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: context.textPrimary,
                          ),
                        ),
                      ),
                      TextButton(
                        style: TextButton.styleFrom(
                          minimumSize: const Size(48, 40),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        onPressed: _isImporting
                            ? null
                            : () => _toggleAll(!allSelected),
                        child: Text(
                          allSelected ? 'Seçimi Kaldır' : 'Tümünü Seç',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: context.accentPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _entries.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (itemCtx, index) {
                      final entry = _entries[index];
                      return _BulkEntryTile(
                        entry: entry,
                        enabled: !_isImporting,
                        onChanged: (val) {
                          setState(() {
                            final updated = List<BulkParsedEntry>.of(_entries);
                            updated[index] = entry.copyWith(selected: val);
                            _entries = updated;
                          });
                        },
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      backgroundColor: context.primaryButtonBg,
                      foregroundColor: context.primaryButtonFg,
                      disabledBackgroundColor:
                          context.borderSubtle.withValues(alpha: 0.4),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: (selectedCount == 0 || _isImporting)
                        ? null
                        : _importSelected,
                    child: _isImporting
                        ? SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: context.primaryButtonFg,
                            ),
                          )
                        : Text(
                            'Seçilenleri İçe Aktar ($selectedCount)',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _BulkEntryTile extends StatelessWidget {
  final BulkParsedEntry entry;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  const _BulkEntryTile({
    required this.entry,
    required this.enabled,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isPositive = entry.isIncome || entry.isRefund;
    final badgeLabel = entry.isRefund
        ? 'İade'
        : entry.isIncome
            ? 'Gelir'
            : 'Gider';
    final badgeColor = entry.isRefund
        ? AppColors.info
        : entry.isIncome
            ? context.accentGreen
            : context.accentRed;
    final formattedAmount = isPositive
        ? '+${CalculationUtils.formatCurrency(entry.amount)}'
        : CalculationUtils.formatCurrency(entry.amount);

    return Material(
      color: context.surfaceLowColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: entry.selected
              ? context.accentPrimary.withValues(alpha: 0.5)
              : context.borderSubtle,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: CheckboxListTile(
        value: entry.selected,
        onChanged: enabled ? (val) => onChanged(val ?? false) : null,
        controlAffinity: ListTileControlAffinity.leading,
        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        activeColor: context.accentPrimary,
        title: Row(
          children: [
            Expanded(
              child: Text(
                entry.merchant,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: context.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              formattedAmount,
              maxLines: 1,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: badgeColor,
              ),
            ),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Wrap(
            spacing: 6,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 140),
                child: Text(
                  entry.bankName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: context.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  badgeLabel,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: badgeColor,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: context.surfaceMidColor,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  entry.category,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: context.textPrimary,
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
