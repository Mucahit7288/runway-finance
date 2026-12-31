import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import 'sound_service.dart';

enum _ToastType {
  success,
  error,
  warning,
  info,
}

/// Çökme güvenli, ekranın üstünde süzülen (top-floating) modern bildirim banner'ı.
class AppToast {
  AppToast._();

  static OverlayEntry? _currentEntry;
  static int _idCounter = 0;

  static void showSuccess(BuildContext context, String message) {
    AppSoundService.instance.play(UiSound.success);
    _show(context, message: message, type: _ToastType.success);
  }

  static void showError(BuildContext context, String message) {
    AppSoundService.instance.play(UiSound.warning);
    _show(context, message: message, type: _ToastType.error);
  }

  static void showWarning(BuildContext context, String message) {
    AppSoundService.instance.play(UiSound.warning);
    _show(context, message: message, type: _ToastType.warning);
  }

  static void showInfo(BuildContext context, String message) {
    _show(context, message: message, type: _ToastType.info);
  }

  static void dismiss() {
    final entry = _currentEntry;
    _currentEntry = null;
    if (entry != null && entry.mounted) {
      try {
        entry.remove();
      } catch (_) {}
    }
  }

  @visibleForTesting
  static void resetForTest() {
    dismiss();
  }

  static void _show(
    BuildContext context, {
    required String message,
    required _ToastType type,
  }) {
    if (!context.mounted) return;
    dismiss();

    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null || !overlay.mounted) return;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final toastId = ++_idCounter;

    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _TopToastOverlay(
        toastId: toastId,
        message: message,
        type: type,
        isDark: isDark,
        onDismiss: () {
          if (_currentEntry == entry) {
            dismiss();
          } else if (entry.mounted) {
            try {
              entry.remove();
            } catch (_) {}
          }
        },
      ),
    );

    try {
      overlay.insert(entry);
      _currentEntry = entry;
    } catch (_) {
      _currentEntry = null;
    }
  }
}

class _TopToastOverlay extends StatefulWidget {
  final int toastId;
  final String message;
  final _ToastType type;
  final bool isDark;
  final VoidCallback onDismiss;

  const _TopToastOverlay({
    required this.toastId,
    required this.message,
    required this.type,
    required this.isDark,
    required this.onDismiss,
  });

  @override
  State<_TopToastOverlay> createState() => _TopToastOverlayState();
}

class _TopToastOverlayState extends State<_TopToastOverlay>
    with TickerProviderStateMixin {
  late final AnimationController _controller;
  late final AnimationController _lifeController;
  late final Animation<Offset> _slideAnimation;
  late final Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
    );
    _lifeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          widget.onDismiss();
        }
      });
    final curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -0.35),
      end: Offset.zero,
    ).animate(curved);
    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(curved);
    _controller.forward();
    _lifeController.forward();
  }

  @override
  void dispose() {
    _lifeController.dispose();
    _controller.dispose();
    super.dispose();
  }

  ({IconData icon, Color accent}) _visuals() {
    final isDark = widget.isDark;
    return switch (widget.type) {
      _ToastType.success => (
          icon: Icons.check_circle,
          accent: isDark ? const Color(0xFF34D399) : AppColors.secondary,
        ),
      _ToastType.error => (
          icon: Icons.error_outline,
          accent: isDark ? const Color(0xFFF87171) : AppColors.error,
        ),
      _ToastType.warning => (
          icon: Icons.warning_amber_rounded,
          accent: isDark ? AppColors.warning : AppColors.onWarningContainer,
        ),
      _ToastType.info => (
          icon: Icons.info_outline,
          accent: isDark ? const Color(0xFF60A5FA) : AppColors.info,
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final visuals = _visuals();
    final isDark = widget.isDark;
    final surfaceColor =
        isDark ? const Color(0xFF1C2330) : const Color(0xFFFFFFFF);
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.09)
        : const Color(0xFFE5E7EB);
    final textColor =
        isDark ? const Color(0xFFF0F3F6) : AppColors.onSurface;

    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.only(top: 12, left: 16, right: 16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: SlideTransition(
                position: _slideAnimation,
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: Dismissible(
                    key: ValueKey<int>(widget.toastId),
                    direction: DismissDirection.up,
                    onDismissed: (_) => widget.onDismiss(),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: widget.onDismiss,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: surfaceColor,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: borderColor, width: 1),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(
                                  alpha: isDark ? 0.34 : 0.08,
                                ),
                                blurRadius: 20,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.max,
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: visuals.accent.withValues(
                                    alpha: isDark ? 0.18 : 0.12,
                                  ),
                                ),
                                child: Icon(
                                  visuals.icon,
                                  size: 18,
                                  color: visuals.accent,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  widget.message,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: textColor,
                                    height: 1.3,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
