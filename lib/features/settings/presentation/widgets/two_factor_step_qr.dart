import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/theme_colors.dart';

// ── ADIM 2: QR Kod & Kurulum Anahtarı ────────────────────────────────────────

class TwoFactorStepQr extends StatelessWidget {
  final String secretKey;
  final VoidCallback onCopied;

  const TwoFactorStepQr({
    super.key,
    required this.secretKey,
    required this.onCopied,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Header kart
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.cardColor,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color:
                    Colors.black.withValues(alpha: context.isDark ? 0.2 : 0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: context.surfaceLowColor,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(Icons.shield, size: 32, color: context.textPrimary),
              ),
              const SizedBox(height: 10),
              Text(
                'Authenticator ile 2FA',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: context.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Google Authenticator, 1Password veya Authy uygulamanızla aşağıdaki QR kodu tarayın.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: context.textMuted,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // QR + Anahtar kartı
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.cardColor,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color:
                    Colors.black.withValues(alpha: context.isDark ? 0.2 : 0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              // QR
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 12,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 192,
                      height: 192,
                      child: CustomPaint(painter: _QrPainter()),
                    ),
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.08),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: const Icon(Icons.lock,
                          size: 18, color: AppColors.onSurface),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // MANUEL KURULUM ANAHTARI label
              Text(
                'MANUEL KURULUM ANAHTARI',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: context.textMuted,
                ),
              ),
              const SizedBox(height: 8),

              // Anahtar + kopyala
              _CopyKeyRow(secretKey: secretKey, onCopied: onCopied),
              const SizedBox(height: 10),

              // Güvenlik notu
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: context.surfaceLowColor.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline,
                        size: 18, color: context.textMuted),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Bu anahtarı güvenli yerde saklayın. Cihazınızı kaybederseniz hesabınıza erişmek için zorunludur.',
                        style: TextStyle(
                          fontSize: 13,
                          color: context.textMuted,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }
}

// QR CustomPainter — HTML SVG'yi birebir yansıtır
class _QrPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 100.0;
    final p = Paint()..style = PaintingStyle.fill;

    void rect(double x, double y, double w, double h, Color color,
        {double r = 2}) {
      p.color = color;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x * scale, y * scale, w * scale, h * scale),
          Radius.circular(r * scale),
        ),
        p,
      );
    }

    // Background
    rect(0, 0, 100, 100, const Color(0xFFF8FAFC), r: 12);

    // Top-left corner
    rect(10, 10, 26, 26, const Color(0xFF000000), r: 4);
    rect(14, 14, 18, 18, const Color(0xFFFFFFFF), r: 2);
    rect(18, 18, 10, 10, const Color(0xFF000000), r: 1);

    // Top-right corner
    rect(64, 10, 26, 26, const Color(0xFF000000), r: 4);
    rect(68, 14, 18, 18, const Color(0xFFFFFFFF), r: 2);
    rect(72, 18, 10, 10, const Color(0xFF000000), r: 1);

    // Bottom-left corner
    rect(10, 64, 26, 26, const Color(0xFF000000), r: 4);
    rect(14, 68, 18, 18, const Color(0xFFFFFFFF), r: 2);
    rect(18, 72, 10, 10, const Color(0xFF000000), r: 1);

    // Data modules (from HTML SVG)
    rect(42, 12, 6, 6, const Color(0xFF000000), r: 1);
    rect(52, 12, 6, 12, const Color(0xFF000000), r: 1);
    rect(42, 24, 8, 6, const Color(0xFF000000), r: 1);
    rect(12, 44, 8, 6, const Color(0xFF000000), r: 1);
    rect(26, 42, 12, 6, const Color(0xFF000000), r: 1);
    rect(16, 52, 6, 8, const Color(0xFF000000), r: 1);
    rect(28, 52, 8, 6, const Color(0xFF000000), r: 1);

    // Center position marker
    rect(42, 38, 16, 16, const Color(0xFF000000), r: 3);
    rect(46, 42, 8, 8, const Color(0xFFFFFFFF), r: 2);
    rect(48, 44, 4, 4, const Color(0xFF000000), r: 0);

    // More data modules
    rect(64, 42, 10, 6, const Color(0xFF000000), r: 1);
    rect(78, 42, 10, 8, const Color(0xFF000000), r: 1);
    rect(64, 52, 8, 6, const Color(0xFF000000), r: 1);
    rect(76, 54, 14, 6, const Color(0xFF000000), r: 1);
    rect(44, 62, 6, 10, const Color(0xFF000000), r: 1);
    rect(54, 60, 8, 6, const Color(0xFF000000), r: 1);
    rect(44, 78, 12, 8, const Color(0xFF000000), r: 1);
    rect(64, 68, 10, 6, const Color(0xFF000000), r: 1);
    rect(78, 68, 12, 10, const Color(0xFF000000), r: 1);
    rect(64, 80, 8, 10, const Color(0xFF000000), r: 1);
    rect(76, 82, 14, 8, const Color(0xFF000000), r: 1);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// Kopyalanabilir anahtar satırı
class _CopyKeyRow extends StatefulWidget {
  final String secretKey;
  final VoidCallback onCopied;

  const _CopyKeyRow({required this.secretKey, required this.onCopied});

  @override
  State<_CopyKeyRow> createState() => _CopyKeyRowState();
}

class _CopyKeyRowState extends State<_CopyKeyRow> {
  bool _copied = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: context.surfaceLowColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              widget.secretKey,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 15,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.5,
                color: context.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () {
              HapticFeedback.lightImpact();
              Clipboard.setData(
                  ClipboardData(text: widget.secretKey.replaceAll(' - ', '')));
              setState(() => _copied = true);
              widget.onCopied();
              Future.delayed(const Duration(milliseconds: 2000), () {
                if (mounted) setState(() => _copied = false);
              });
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: _copied
                    ? (context.isDark
                        ? context.accentGreen.withValues(alpha: 0.18)
                        : AppColors.secondaryContainer)
                    : context.cardColor,
                borderRadius: BorderRadius.circular(8),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 4,
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _copied ? Icons.check : Icons.content_copy,
                    size: 16,
                    color: _copied ? context.accentGreen : context.textPrimary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _copied ? 'Kopyalandı!' : 'Kopyala',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color:
                          _copied ? context.accentGreen : context.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
