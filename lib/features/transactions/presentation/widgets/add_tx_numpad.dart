import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/theme_colors.dart';
import 'add_tx_models.dart';

/// Sayısal tuş takımı.
class AddTxNumericKeypad extends StatelessWidget {
  final ValueChanged<String> onPress;
  final VoidCallback onBackspace;

  const AddTxNumericKeypad({
    super.key,
    required this.onPress,
    required this.onBackspace,
  });

  @override
  Widget build(BuildContext context) {
    const keys = ['1', '2', '3', '4', '5', '6', '7', '8', '9', ',', '0', '⌫'];

    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 5,
        crossAxisSpacing: 5,
        childAspectRatio: 2.35,
        children: keys.map((k) {
          final isBackspace = k == '⌫';
          return _KeypadButton(
            label: k,
            isBackspace: isBackspace,
            onTap: isBackspace ? null : () => onPress(k),
            onBackspace: isBackspace ? onBackspace : null,
          );
        }).toList(),
      ),
    );
  }
}

class _KeypadButton extends StatelessWidget {
  final String label;
  final bool isBackspace;
  final VoidCallback? onTap;
  final VoidCallback? onBackspace;

  const _KeypadButton({
    required this.label,
    required this.isBackspace,
    this.onTap,
    this.onBackspace,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.bgColor,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: isBackspace ? onBackspace : onTap,
        onLongPress: isBackspace
            ? () {
                HapticFeedback.mediumImpact();
                onBackspace?.call();
              }
            : null,
        borderRadius: BorderRadius.circular(8),
        child: Center(
          child: isBackspace
              ? Icon(
                  Icons.backspace_outlined,
                  size: 20,
                  color: context.textPrimary,
                )
              : Text(
                  label,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 20,
                    fontWeight: FontWeight.w500,
                    color: context.textPrimary,
                  ),
                ),
        ),
      ),
    );
  }
}

/// İşlem kaydetme / onaylama butonu.
class AddTxSaveButton extends StatelessWidget {
  final String label;
  final bool isLoading;
  final bool isSaved;
  final TxType txType;
  final VoidCallback onTap;

  const AddTxSaveButton({
    super.key,
    required this.label,
    required this.isLoading,
    required this.isSaved,
    required this.txType,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isSaved ? AppColors.secondary : context.primaryButtonBg;
    final fg = isSaved ? Colors.white : context.primaryButtonFg;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      width: double.infinity,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(50),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(50),
        child: InkWell(
          onTap: (isLoading || isSaved) ? null : onTap,
          borderRadius: BorderRadius.circular(50),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (isLoading)
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: fg,
                    ),
                  )
                else
                  Icon(
                    Icons.check_circle_outlined,
                    size: 20,
                    color: fg,
                  ),
                const SizedBox(width: 8),
                Flexible(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: Text(
                      label,
                      key: ValueKey(label),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: fg,
                        letterSpacing: -0.2,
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
