import 'package:flutter/material.dart';

import '../../../../core/theme/theme_colors.dart';

// ── Bütçeyi Güncelle Dialogu ──────────────────────────────────────────────────

Future<void> showNotificationsUpdateBudgetDialog({
  required BuildContext context,
  required double currentLimit,
  required ValueChanged<double> onUpdated,
}) {
  final ctrl = TextEditingController(text: currentLimit.toStringAsFixed(0));
  return showDialog(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: dialogContext.cardColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        'Yemek & Sosyal Bütçesi',
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: dialogContext.textPrimary,
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Aylık harcama tavanını güncelleyerek bütçe aşım alarmını yeniden yapılandırın.',
            style: TextStyle(fontSize: 13, color: dialogContext.textMuted),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: ctrl,
            keyboardType: TextInputType.number,
            autofocus: true,
            style: TextStyle(color: dialogContext.textPrimary),
            decoration: InputDecoration(
              prefixText: '₺ ',
              filled: true,
              fillColor: dialogContext.surfaceLowColor,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: Text(
            'Vazgeç',
            style: TextStyle(color: dialogContext.textMuted),
          ),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: dialogContext.primaryButtonBg,
            foregroundColor: dialogContext.primaryButtonFg,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          onPressed: () {
            final val = double.tryParse(ctrl.text.replaceAll('.', ''));
            if (val != null && val > 0) {
              onUpdated(val);
              Navigator.pop(dialogContext);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Yemek & Sosyal bütçesi ₺${val.toStringAsFixed(0)} olarak güncellendi.',
                  ),
                ),
              );
            }
          },
          child: const Text('Güncelle'),
        ),
      ],
    ),
  );
}

// ── Harcamaları İncele Sheet ──────────────────────────────────────────────────

Future<void> showNotificationsInspectExpensesSheet(BuildContext context) {
  return showModalBottomSheet(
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Yemek & Sosyal Harcamaları',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: sheetCtx.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                flex: 0,
                child: Text(
                  'Toplam ₺3.740',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: sheetCtx.accentRed,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const NotificationsExpensePreviewRow(
            merchant: 'Starbucks Coffee',
            date: 'Bugün, 14:30',
            amount: '₺185,00',
          ),
          const NotificationsExpensePreviewRow(
            merchant: 'Midpoint Restoran',
            date: 'Dün, 20:15',
            amount: '₺1.240,00',
          ),
          const NotificationsExpensePreviewRow(
            merchant: 'Migros Yemek',
            date: '10 Kasım, 13:00',
            amount: '₺320,00',
          ),
        ],
      ),
    ),
  );
}

// ── Bildirim Tercihleri Sheet ─────────────────────────────────────────────────

Future<void> showNotificationsPreferencesSheet(BuildContext context) {
  bool p1 = true;
  bool p2 = true;
  bool p3 = true;
  bool p4 = false;

  return showModalBottomSheet(
    context: context,
    backgroundColor: context.cardColor,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => StatefulBuilder(
      builder: (ctx, setSheetState) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: ctx.borderSubtle,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(
              'Bildirim Tercihleri & Eşikler',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: ctx.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Hangi durumlarda anlık push uyarısı ve sesli bildirim almak istediğinizi belirleyin.',
              style: TextStyle(fontSize: 13, color: ctx.textMuted),
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              value: p1,
              contentPadding: EdgeInsets.zero,
              activeTrackColor: ctx.accentGreen,
              title: Text(
                'Bütçe Aşım Alarmları (%80 & %100)',
                style: TextStyle(color: ctx.textPrimary),
              ),
              subtitle: Text(
                'Kategori harcama tavanına yaklaşıldığında uyar',
                style: TextStyle(color: ctx.textMuted),
              ),
              onChanged: (v) => setSheetState(() => p1 = v),
            ),
            Divider(color: ctx.borderSubtle),
            SwitchListTile(
              value: p2,
              contentPadding: EdgeInsets.zero,
              activeTrackColor: ctx.accentGreen,
              title: Text(
                'Kredi ve Fatura Hatırlatıcıları',
                style: TextStyle(color: ctx.textPrimary),
              ),
              subtitle: Text(
                'Son ödeme gününden 3 gün ve 1 gün önce bildir',
                style: TextStyle(color: ctx.textMuted),
              ),
              onChanged: (v) => setSheetState(() => p2 = v),
            ),
            Divider(color: ctx.borderSubtle),
            SwitchListTile(
              value: p3,
              contentPadding: EdgeInsets.zero,
              activeTrackColor: ctx.accentGreen,
              title: Text(
                'Haftalık Tasarruf Özeti',
                style: TextStyle(color: ctx.textPrimary),
              ),
              subtitle: Text(
                'Her Pazartesi sabahı analiz raporu gönder',
                style: TextStyle(color: ctx.textMuted),
              ),
              onChanged: (v) => setSheetState(() => p3 = v),
            ),
            Divider(color: ctx.borderSubtle),
            SwitchListTile(
              value: p4,
              contentPadding: EdgeInsets.zero,
              activeTrackColor: ctx.accentGreen,
              title: Text(
                'Gece Sessiz Modu (00:00 - 08:00)',
                style: TextStyle(color: ctx.textPrimary),
              ),
              subtitle: Text(
                'Acil durumlar dışında bildirimleri sessize al',
                style: TextStyle(color: ctx.textMuted),
              ),
              onChanged: (v) => setSheetState(() => p4 = v),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: ctx.primaryButtonBg,
                  foregroundColor: ctx.primaryButtonFg,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Bildirim tercihleri güncellendi.'),
                    ),
                  );
                },
                child: const Text(
                  'Tercihleri Kaydet',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

// ── Diğer İşlemler Sheet ──────────────────────────────────────────────────────

Future<void> showNotificationsMoreMenu({
  required BuildContext context,
  required VoidCallback onMarkAllRead,
  required VoidCallback onClearAll,
  required VoidCallback onOpenPreferences,
}) {
  return showModalBottomSheet(
    context: context,
    backgroundColor: context.cardColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: sheetContext.borderSubtle,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          NotificationsMoreMenuRow(
            icon: Icons.done_all,
            label: 'Tümünü Okundu Say',
            onTap: () {
              Navigator.pop(sheetContext);
              onMarkAllRead();
            },
          ),
          NotificationsMoreMenuRow(
            icon: Icons.delete_sweep_outlined,
            label: 'Tüm Bildirimleri Temizle',
            onTap: () {
              Navigator.pop(sheetContext);
              onClearAll();
            },
          ),
          NotificationsMoreMenuRow(
            icon: Icons.tune,
            label: 'Bildirim Tercihleri',
            onTap: () {
              Navigator.pop(sheetContext);
              onOpenPreferences();
            },
          ),
        ],
      ),
    ),
  );
}

// ── Yardımcı Satırlar ─────────────────────────────────────────────────────────

class NotificationsMoreMenuRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const NotificationsMoreMenuRow({
    super.key,
    required this.icon,
    required this.label,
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
              Icon(icon, size: 22, color: context.textMuted),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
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

class NotificationsExpensePreviewRow extends StatelessWidget {
  final String merchant;
  final String date;
  final String amount;

  const NotificationsExpensePreviewRow({
    super.key,
    required this.merchant,
    required this.date,
    required this.amount,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  merchant,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: context.textPrimary,
                  ),
                ),
                Text(
                  date,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: context.textMuted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            flex: 0,
            child: Text(
              amount,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: context.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
