import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme.dart';

/// Shown at the very bottom of the shop when there are no more products.
/// Plays when it scrolls into view: the bag pops in and bounces, little hearts
/// float up, then the text and "Back to top" button fade in.
class EndOfListFooter extends StatefulWidget {
  final VoidCallback? onBackToTop;
  const EndOfListFooter({super.key, this.onBackToTop});

  @override
  State<EndOfListFooter> createState() => _EndOfListFooterState();
}

class _EndOfListFooterState extends State<EndOfListFooter> with TickerProviderStateMixin {
  // one-time entrance (built lazily, so it starts when the user reaches the end)
  late final _intro = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..forward();
  // endless gentle float + hearts
  late final _loop = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..repeat();

  @override
  void dispose() {
    _intro.dispose();
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pop = CurvedAnimation(parent: _intro, curve: const Interval(0, 0.6, curve: Curves.elasticOut));
    final fade = CurvedAnimation(parent: _intro, curve: const Interval(0.45, 1, curve: Curves.easeOut));

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 36, 24, 16),
      child: Column(children: [
        // ----- dotted divider -----
        Row(children: [
          Expanded(child: Divider(color: AppColors.border, thickness: 1.2)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Icon(Icons.favorite_rounded, size: 14, color: AppColors.pink.withValues(alpha: 0.6)),
          ),
          Expanded(child: Divider(color: AppColors.border, thickness: 1.2)),
        ]),
        const SizedBox(height: 18),

        // ----- bag + floating hearts -----
        SizedBox(
          width: 140,
          height: 120,
          child: AnimatedBuilder(
            animation: Listenable.merge([_intro, _loop]),
            builder: (context, _) {
              final t = _loop.value;
              final float = math.sin(t * 2 * math.pi) * 6;
              return Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
                for (var i = 0; i < 3; i++) _heart(i, t, fade.value),
                Transform.translate(
                  offset: Offset(0, float),
                  child: Transform.scale(
                    scale: pop.value,
                    child: Transform.rotate(
                      angle: math.sin(t * 2 * math.pi) * 0.06,
                      child: Container(
                        width: 78,
                        height: 78,
                        decoration: BoxDecoration(
                          gradient: AppGradients.brand,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.pink.withValues(alpha: 0.35),
                              blurRadius: 24,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: const Icon(Icons.shopping_bag_rounded, color: Colors.white, size: 38),
                      ),
                    ),
                  ),
                ),
              ]);
            },
          ),
        ),
        const SizedBox(height: 14),

        // ----- text + button -----
        FadeTransition(
          opacity: fade,
          child: SlideTransition(
            position: Tween(begin: const Offset(0, 0.3), end: Offset.zero).animate(fade),
            child: Column(children: [
              Text("You've seen it all! 🎉",
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.ink)),
              const SizedBox(height: 6),
              Text('New styles arrive often. Check back soon!',
                  textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted, fontSize: 13.5)),
              if (widget.onBackToTop != null) ...[
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 42),
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    shape: const StadiumBorder(),
                  ),
                  onPressed: widget.onBackToTop,
                  icon: const Icon(Icons.keyboard_arrow_up_rounded),
                  label: const Text('Back to top'),
                ),
              ],
            ]),
          ),
        ),
      ]),
    );
  }

  /// Small heart that rises and fades, each one starting at a different time
  Widget _heart(int i, double t, double appear) {
    final phase = (t + i / 3) % 1.0; // 0..1
    final dx = [-46.0, 44.0, -8.0][i];
    final size = [16.0, 13.0, 11.0][i];
    return Positioned(
      left: 70 + dx - size / 2,
      top: 70 - phase * 70,
      child: Opacity(
        opacity: (appear * (1 - phase) * 0.9).clamp(0.0, 1.0),
        child: Icon(Icons.favorite_rounded, size: size, color: i == 1 ? AppColors.pinkLight : AppColors.pink),
      ),
    );
  }
}
