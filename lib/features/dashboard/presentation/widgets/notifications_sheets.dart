import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';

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
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text(
        'Yemek & Sosyal Bütçesi',
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppColors.onSurface,
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Aylık harcama tavanını güncelleyerek bütçe aşım alarmını yeniden yapılandırın.',
            style: TextStyle(fontSize: 13, color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: ctrl,
            keyboardType: TextInputType.number,
            autofocus: true,
            decoration: InputDecoration(
              prefixText: '₺ ',
              filled: true,
              fillColor: AppColors.surfaceContainerLow,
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
          child: const Text(
            'Vazgeç',
            style: TextStyle(color: AppColors.onSurfaceVariant),
          ),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.onSurface,
            foregroundColor: Colors.white,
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
          const Row(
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
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              SizedBox(width: 8),
              Flexible(
                flex: 0,
                child: Text(
                  'Toplam ₺3.740',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.error,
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
    backgroundColor: AppColors.surfaceContainerLowest,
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
                  color: AppColors.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const Text(
              'Bildirim Tercihleri & Eşikler',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.onSurface,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Hangi durumlarda anlık push uyarısı ve sesli bildirim almak istediğinizi belirleyin.',
              style: TextStyle(fontSize: 13, color: AppColors.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              value: p1,
              contentPadding: EdgeInsets.zero,
              activeTrackColor: AppColors.secondary,
              title: const Text('Bütçe Aşım Alarmları (%80 & %100)'),
              subtitle: const Text(
                'Kategori harcama tavanına yaklaşıldığında uyar',
              ),
              onChanged: (v) => setSheetState(() => p1 = v),
            ),
            const Divider(),
            SwitchListTile(
              value: p2,
              contentPadding: EdgeInsets.zero,
              activeTrackColor: AppColors.secondary,
              title: const Text('Kredi ve Fatura Hatırlatıcıları'),
              subtitle: const Text(
                'Son ödeme gününden 3 gün ve 1 gün önce bildir',
              ),
              onChanged: (v) => setSheetState(() => p2 = v),
            ),
            const Divider(),
            SwitchListTile(
              value: p3,
              contentPadding: EdgeInsets.zero,
              activeTrackColor: AppColors.secondary,
              title: const Text('Haftalık Tasarruf Özeti'),
              subtitle: const Text(
                'Her Pazartesi sabahı analiz raporu gönder',
              ),
              onChanged: (v) => setSheetState(() => p3 = v),
            ),
            const Divider(),
            SwitchListTile(
              value: p4,
              contentPadding: EdgeInsets.zero,
              activeTrackColor: AppColors.secondary,
              title: const Text('Gece Sessiz Modu (00:00 - 08:00)'),
              subtitle: const Text(
                'Acil durumlar dışında bildirimleri sessize al',
              ),
              onChanged: (v) => setSheetState(() => p4 = v),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.onSurface,
                  foregroundColor: Colors.white,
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
    backgroundColor: AppColors.surfaceContainerLowest,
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
              color: AppColors.outlineVariant,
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
              Icon(icon, size: 22, color: AppColors.onSurfaceVariant),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: AppColors.onSurface,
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
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                Text(
                  date,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.onSurfaceVariant,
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
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}
