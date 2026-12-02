import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';

// ── 5. Kaydet Butonu ──────────────────────────────────────────────────────────

class AddSubSaveButton extends StatelessWidget {
  final bool isSaving;
  final bool isSaved;
  final bool isEdit;
  final VoidCallback onTap;

  const AddSubSaveButton({
    super.key,
    required this.isSaving,
    required this.isSaved,
    required this.isEdit,
    required this.onTap,
  });

  String get _label {
    if (isSaved) return 'Abonelik Kaydedildi!';
    if (isSaving) return 'Kaydediliyor...';
    return isEdit ? 'Değişiklikleri Kaydet' : 'Aboneliği Kaydet';
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      width: double.infinity,
      height: 56,
      decoration: BoxDecoration(
        color: isSaved ? AppColors.secondary : AppColors.onSurface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: (isSaving || isSaved) ? null : onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (isSaving)
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                else if (isSaved)
                  const Icon(Icons.done_all, size: 22, color: Colors.white)
                else
                  const Icon(Icons.check_circle_outlined,
                      size: 22, color: Colors.white),
                const SizedBox(width: 8),
                Flexible(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: Text(
                      _label,
                      key: ValueKey(_label),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
