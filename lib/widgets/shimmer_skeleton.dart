import 'package:flutter/material.dart';
import 'neo_card.dart';

/// Placeholder skeleton dengan efek shimmer tonal Material 3.
class ShimmerListPlaceholder extends StatefulWidget {
  final int itemCount;
  final EdgeInsetsGeometry padding;
  final bool shrinkWrap;
  final ScrollPhysics? physics;

  const ShimmerListPlaceholder({
    super.key,
    this.itemCount = 4,
    this.padding = const EdgeInsets.fromLTRB(24, 4, 24, 24),
    this.shrinkWrap = false,
    this.physics,
  });

  @override
  State<ShimmerListPlaceholder> createState() => _ShimmerListPlaceholderState();
}

class _ShimmerListPlaceholderState extends State<ShimmerListPlaceholder>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1350),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final scheme = Theme.of(context).colorScheme;
    final baseColor = scheme.surfaceContainerHighest.withValues(alpha: 0.65);
    final highlightColor = scheme.surfaceContainerLow;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final slide = reduceMotion ? 0.5 : _controller.value;
        final shimmerGradient = LinearGradient(
          begin: Alignment(-1.4 + (slide * 2.8), -0.2),
          end: Alignment(-0.4 + (slide * 2.8), 0.2),
          colors: [baseColor, highlightColor, baseColor],
        );

        return ListView.separated(
          padding: widget.padding,
          shrinkWrap: widget.shrinkWrap,
          physics: widget.physics ??
              (widget.shrinkWrap
                  ? const NeverScrollableScrollPhysics()
                  : const ClampingScrollPhysics()),
          itemCount: widget.itemCount,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) => _ShimmerCardItem(
            gradient: shimmerGradient,
          ),
        );
      },
    );
  }
}

class _ShimmerCardItem extends StatelessWidget {
  final Gradient gradient;

  const _ShimmerCardItem({required this.gradient});

  Widget _bone({
    required double height,
    double? width,
    double radius = 8,
  }) {
    return Container(
      height: height,
      width: width,
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return NeoCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      child: Row(
        children: [
          _bone(height: 42, width: 42, radius: 12),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _bone(height: 16, width: double.infinity, radius: 6),
                const SizedBox(height: 6),
                _bone(height: 12, width: 170, radius: 6),
              ],
            ),
          ),
          const SizedBox(width: 12),
          _bone(height: 24, width: 64, radius: 8),
        ],
      ),
    );
  }
}
