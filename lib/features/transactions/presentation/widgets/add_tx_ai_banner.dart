import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/theme_colors.dart';

/// AI fiş/ekran görüntüsü okuma ve sesli komut hızlı erişim şeridi.
class AddTxAiBanner extends StatelessWidget {
  final VoidCallback onScanTap;
  final VoidCallback? onVoiceTap;

  const AddTxAiBanner({
    super.key,
    required this.onScanTap,
    this.onVoiceTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Material(
            color: context.isDark
                ? context.accentGreen.withValues(alpha: 0.16)
                : AppColors.secondaryContainer.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              onTap: onScanTap,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: context.accentGreen.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.auto_awesome,
                      size: 16,
                      color: context.accentGreen,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Ekran Görüntüsünden Gider Okut (AI)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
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
        ),
        if (onVoiceTap != null) ...[
          const SizedBox(width: 8),
          Material(
            color: context.cardColor,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              onTap: () {
                HapticFeedback.selectionClick();
                onVoiceTap!();
              },
              borderRadius: BorderRadius.circular(12),
              child: Tooltip(
                message: 'Sesli komut ile ekle',
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: context.borderSubtle.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Icon(
                    Icons.mic_none_outlined,
                    size: 18,
                    color: context.textPrimary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
