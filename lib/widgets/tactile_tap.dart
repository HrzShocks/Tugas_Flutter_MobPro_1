import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Pembungkus interaksi sentuh (micro-interaction) dengan animasi scale halus,
/// haptic feedback ringan di mobile, dan kursor pointer di web/desktop.
class TactileTap extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double pressedScale;
  final bool enableHaptic;
  final String? semanticLabel;

  const TactileTap({
    super.key,
    required this.child,
    this.onTap,
    this.pressedScale = 0.97,
    this.enableHaptic = true,
    this.semanticLabel,
  });

  @override
  State<TactileTap> createState() => _TactileTapState();
}

class _TactileTapState extends State<TactileTap> {
  bool _isPressed = false;

  bool get _isEnabled => widget.onTap != null;

  void _setPressed(bool value) {
    if (!_isEnabled || _isPressed == value) return;
    setState(() => _isPressed = value);
  }

  void _handleTap() {
    if (!_isEnabled) return;
    if (widget.enableHaptic) {
      HapticFeedback.selectionClick();
    }
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final scale = (_isPressed && !reduceMotion) ? widget.pressedScale : 1.0;

    return Semantics(
      button: _isEnabled,
      enabled: _isEnabled,
      label: widget.semanticLabel,
      child: MouseRegion(
        cursor: _isEnabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: _isEnabled ? (_) => _setPressed(true) : null,
          onTapUp: _isEnabled ? (_) => _setPressed(false) : null,
          onTapCancel: _isEnabled ? () => _setPressed(false) : null,
          onTap: _isEnabled ? _handleTap : null,
          child: AnimatedScale(
            scale: scale,
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 110),
            curve: Curves.easeOutCubic,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
