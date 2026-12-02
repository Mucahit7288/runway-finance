import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/app_colors.dart';
import '../core/theme/theme_colors.dart';
import '../features/auth/providers/auth_provider.dart';
import '../features/dashboard/providers/capital_provider.dart';
import '../features/transactions/providers/account_provider.dart';
import '../services/report_export_service.dart';

enum _ExportPeriod { thisMonth, lastMonth, allTime }

/// PDF, Excel (.xlsx) ve CSV finansal rapor dışa aktarım ve paylaşım alt paneli.
class ReportExportSheet extends ConsumerStatefulWidget {
  const ReportExportSheet({super.key});

  static Future<void> show(BuildContext context, WidgetRef ref) {
    HapticFeedback.selectionClick();
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const ReportExportSheet(),
    );
  }

  @override
  ConsumerState<ReportExportSheet> createState() => _ReportExportSheetState();
}

class _ReportExportSheetState extends ConsumerState<ReportExportSheet> {
  _ExportPeriod _period = _ExportPeriod.thisMonth;
  bool _busy = false;

  String get _periodLabel {
    switch (_period) {
      case _ExportPeriod.thisMonth:
        return 'Bu Ay';
      case _ExportPeriod.lastMonth:
        return 'Geçen Ay';
      case _ExportPeriod.allTime:
        return 'Tüm Zamanlar';
    }
  }

  List<TransactionEntry> _filterTransactions(List<TransactionEntry> all) {
    final now = DateTime.now();
    switch (_period) {
      case _ExportPeriod.thisMonth:
        return all
            .where((t) => t.date.year == now.year && t.date.month == now.month)
            .toList();
      case _ExportPeriod.lastMonth:
        final prev = DateTime(now.year, now.month - 1);
        return all
            .where(
              (t) => t.date.year == prev.year && t.date.month == prev.month,
            )
            .toList();
      case _ExportPeriod.allTime:
        return all;
    }
  }

  Future<void> _runExport(String format) async {
    if (_busy) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final navigator = Navigator.of(context);

    try {
      final cap = ref.read(capitalProvider);
      final accounts = ref.read(accountsProvider);
      final totalAssets = accounts.isNotEmpty
          ? ref.read(totalAccountsBalanceProvider)
          : cap.remainingCapital;
      final user = ref.read(authProvider);
      final filtered = _filterTransactions(cap.recentTransactions);
      final periodExpense = filtered.fold(0.0, (s, t) => s + t.amount);

      if (format == 'pdf') {
        await ReportExportService.instance.exportAndSharePdf(
          transactions: filtered,
          totalAssets: totalAssets,
          monthlyIncome: cap.totalCapital,
          monthlyExpense: periodExpense,
          dailyLimit: cap.dailySpendingLimit,
          monthlyLimit: cap.monthlySpendingLimit,
          periodLabel: _periodLabel,
          userName: user.name,
        );
      } else if (format == 'xlsx') {
        await ReportExportService.instance.exportAndShareExcel(
          transactions: filtered,
          totalAssets: totalAssets,
          monthlyIncome: cap.totalCapital,
          monthlyExpense: periodExpense,
          periodLabel: _periodLabel,
        );
      } else {
        await ReportExportService.instance.exportAndShareCsv(
          transactions: filtered,
          periodLabel: _periodLabel,
        );
      }

      if (!mounted) return;
      navigator.pop();
    } catch (e) {
      if (!mounted) return;
      messenger?.showSnackBar(
        SnackBar(
          content: Text('Rapor dışa aktarılamadı: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cap = ref.watch(capitalProvider);
    final count = _filterTransactions(cap.recentTransactions).length;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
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
              'Finansal Rapor Dışa Aktar',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: context.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Seçili dönemde $count işlem bulundu. WhatsApp, E-posta veya Drive ile paylaşabilirsiniz.',
              style: TextStyle(
                fontSize: 12,
                color: context.textMuted,
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              children: _ExportPeriod.values.map((p) {
                final selected = p == _period;
                final label = p == _ExportPeriod.thisMonth
                    ? 'Bu Ay'
                    : (p == _ExportPeriod.lastMonth
                        ? 'Geçen Ay'
                        : 'Tüm Zamanlar');
                return ChoiceChip(
                  label: Text(label),
                  selected: selected,
                  selectedColor: context.primaryButtonBg,
                  backgroundColor: context.surfaceLowColor,
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: selected
                        ? context.primaryButtonFg
                        : context.textPrimary,
                  ),
                  onSelected: _busy
                      ? null
                      : (_) => setState(() => _period = p),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            if (_busy)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(child: CircularProgressIndicator()),
              )
            else ...[
              _ExportTile(
                icon: Icons.picture_as_pdf_outlined,
                color: context.accentRed,
                title: 'PDF Finansal Özet Raporu',
                subtitle: 'A4 formatında kategori dağılımı ve işlem tablosu',
                onTap: () => _runExport('pdf'),
              ),
              Divider(height: 1, color: context.borderSubtle),
              _ExportTile(
                icon: Icons.table_chart_outlined,
                color: context.accentGreen,
                title: 'Excel Çalışma Kitabı (.xlsx)',
                subtitle: 'Özet ve İşlemler sekmeleriyle muhasebe tablosu',
                onTap: () => _runExport('xlsx'),
              ),
              Divider(height: 1, color: context.borderSubtle),
              _ExportTile(
                icon: Icons.description_outlined,
                color: context.textPrimary,
                title: 'CSV İşlem Dökümü (.csv)',
                subtitle: 'Türkçe karakter uyumlu (UTF-8 BOM) ham tablo',
                onTap: () => _runExport('csv'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ExportTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ExportTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: context.surfaceLowColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 22),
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
                      fontSize: 14,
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
                      fontSize: 12,
                      color: context.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.ios_share_outlined,
              size: 18,
              color: context.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
