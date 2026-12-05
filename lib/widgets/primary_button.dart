import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_palette.dart';

/// Tombol 3D tekan ala Duolingo dengan bibir bawah tebal yang terasa membal
/// saat ditekan (*tactile push-down physics*).
class PrimaryButton extends StatefulWidget {
  final String text;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Gradient? gradient;
  final bool isLoading;
  final String? loadingText;

  const PrimaryButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.icon,
    this.gradient,
    this.isLoading = false,
    this.loadingText,
  });

  @override
  State<PrimaryButton> createState() => _PrimaryButtonState();
}

class _PrimaryButtonState extends State<PrimaryButton> {
  bool _isPressed = false;

  bool get _isInteractive => !widget.isLoading && widget.onPressed != null;

  @override
  Widget build(BuildContext context) {
    final activeGradient = widget.gradient ?? AppPalette.ctaOrangeGradient;
    final baseColor = (activeGradient is LinearGradient &&
            activeGradient.colors.isNotEmpty)
        ? activeGradient.colors.first
        : AppPalette.amber;
    final lipColor = AppPalette.lipColorFor(baseColor);
    final pressedOffset = _isPressed && _isInteractive ? 4.0 : 0.0;

    return Semantics(
      button: _isInteractive,
      enabled: _isInteractive,
      label: widget.text,
      child: MouseRegion(
        cursor: _isInteractive
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: _isInteractive
              ? (_) => setState(() => _isPressed = true)
              : null,
          onTapUp: _isInteractive
              ? (_) => setState(() => _isPressed = false)
              : null,
          onTapCancel: _isInteractive
              ? () => setState(() => _isPressed = false)
              : null,
          onTap: _isInteractive
              ? () {
                  HapticFeedback.mediumImpact();
                  widget.onPressed?.call();
                }
              : null,
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 160),
            opacity: _isInteractive ? 1.0 : 0.72,
            child: SizedBox(
              width: double.infinity,
              height: 56,
              child: Stack(
                children: [
                  // Lapisan bibir bawah 3D
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 5,
                    bottom: 0,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: lipColor,
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                  ),
                  // Permukaan tombol utama yang ikut turun saat ditekan
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 90),
                    curve: Curves.easeOutCubic,
                    left: 0,
                    right: 0,
                    top: pressedOffset,
                    bottom: 5 - pressedOffset,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: activeGradient,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Center(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (widget.isLoading) ...[
                              const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                widget.loadingText ?? 'MEMPROSES...',
                                style: GoogleFonts.outfit(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.6,
                                  color: Colors.white,
                                ),
                              ),
                            ] else ...[
                              if (widget.icon != null) ...[
                                Icon(widget.icon,
                                    color: Colors.white, size: 20),
                                const SizedBox(width: 8),
                              ],
                              Text(
                                widget.text,
                                style: GoogleFonts.outfit(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.6,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
