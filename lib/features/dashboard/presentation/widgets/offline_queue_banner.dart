import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/theme_colors.dart';
import '../../../../services/offline_receipt_queue_service.dart';
import '../../../auth/providers/auth_provider.dart';

/// Dashboard banner showing offline connectivity status and pending queued receipts.
class OfflineQueueBanner extends ConsumerWidget {
  const OfflineQueueBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final queueState = ref.watch(offlineReceiptQueueProvider);
    final auth = ref.watch(authProvider);

    if (queueState.isOnline && queueState.pendingCount == 0) {
      return const SizedBox.shrink();
    }

    final isOffline = !queueState.isOnline;
    final pendingCount = queueState.pendingCount;
    final isProcessing = queueState.isProcessing;

    final Color accentColor = isOffline
        ? (context.isDark ? AppColors.warning : AppColors.onWarningContainer)
        : context.accentGreen;
    final IconData icon = isOffline
        ? Icons.cloud_off_rounded
        : (isProcessing ? Icons.sync_rounded : Icons.receipt_long_outlined);

    final String title;
    final String subtitle;

    if (isOffline && pendingCount == 0) {
      title = 'Çevrimdışı Mod';
      subtitle = 'İnternet bağlantısı yok. Eklenen fişler kuyruğa alınır.';
    } else if (isOffline && pendingCount > 0) {
      title = 'Çevrimdışı • Bekleyen Fişler ($pendingCount)';
      subtitle = 'Bağlantı sağlandığında otomatik olarak işlenecek.';
    } else if (isProcessing) {
      title = 'Bekleyen Fişler ($pendingCount)';
      subtitle = 'Kuyruktaki fişler işleniyor...';
    } else {
      title = 'Bekleyen Fişler ($pendingCount)';
      subtitle = 'Bağlantı aktif. Kuyruktaki fişleri şimdi işleyebilirsiniz.';
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: context.cardColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: accentColor.withValues(alpha: 0.35),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 18,
                color: isOffline ? context.textPrimary : accentColor,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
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
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            if (queueState.isOnline && pendingCount > 0 && !isProcessing) ...[
              const SizedBox(width: 8),
              TextButton(
                style: TextButton.styleFrom(
                  backgroundColor: context.accentGreen.withValues(alpha: 0.12),
                  foregroundColor: context.accentGreen,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () {
                  ref
                      .read(offlineReceiptQueueProvider.notifier)
                      .processQueue(apiKey: auth.geminiApiKey);
                },
                child: const Text(
                  'Şimdi İşle',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ] else if (queueState.isOnline && pendingCount > 0 && isProcessing) ...[
              const SizedBox(width: 10),
              SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: context.accentGreen,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
