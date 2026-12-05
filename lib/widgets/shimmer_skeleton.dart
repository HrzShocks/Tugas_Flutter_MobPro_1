import 'package:flutter/material.dart';
import '../utils/app_palette.dart';
import 'neo_card.dart';

/// Placeholder skeleton dengan efek shimmer halus untuk menggantikan spinner polos
/// saat data Firestore sedang dimuat.
class ShimmerListPlaceholder extends StatefulWidget {
  final int itemCount;
  final EdgeInsetsGeometry padding;
  final bool shrinkWrap;
  final ScrollPhysics? physics;

  const ShimmerListPlaceholder({
    super.key,
    this.itemCount = 4,
    this.padding = const EdgeInsets.fromLTRB(24, 4, 24, 120),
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
    final isDark = AppPalette.isDark;
    final baseColor = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : const Color(0xFF0284C7).withValues(alpha: 0.10);
    final highlightColor = isDark
        ? Colors.white.withValues(alpha: 0.18)
        : const Color(0xFF38BDF8).withValues(alpha: 0.24);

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
                  : const BouncingScrollPhysics()),
          itemCount: widget.itemCount,
          separatorBuilder: (_, _) => const SizedBox(height: 14),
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
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _bone(height: 22, width: 110, radius: 10),
              const Spacer(),
              _bone(height: 22, width: 68, radius: 20),
            ],
          ),
          const SizedBox(height: 14),
          _bone(height: 18, width: double.infinity, radius: 8),
          const SizedBox(height: 8),
          _bone(height: 14, width: 190, radius: 8),
          const SizedBox(height: 14),
          Row(
            children: [
              _bone(height: 12, width: 130, radius: 6),
              const Spacer(),
              _bone(height: 12, width: 24, radius: 6),
            ],
          ),
        ],
      ),
    );
  }
}
