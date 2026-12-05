import 'package:flutter/material.dart';
import '../core/theme.dart';

/// Horizontal list with round arrow buttons on the sides, so customers can see
/// that the row slides. Left arrow appears once scrolled; right arrow hides at
/// the end. The right arrow gently "nudges" until the row is scrolled once.
class ArrowScrollRow extends StatefulWidget {
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final double height;
  final double spacing;
  final EdgeInsets padding;
  final double arrowTop; // vertical position of the arrows (null = centered)

  const ArrowScrollRow({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    required this.height,
    this.spacing = 14,
    this.padding = const EdgeInsets.fromLTRB(16, 4, 16, 12),
    this.arrowTop = 0,
  });

  @override
  State<ArrowScrollRow> createState() => _ArrowScrollRowState();
}

class _ArrowScrollRowState extends State<ArrowScrollRow> with SingleTickerProviderStateMixin {
  final _controller = ScrollController();
  late final _nudge = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
    ..repeat(reverse: true);
  bool _canLeft = false;
  bool _canRight = false;
  bool _scrolledOnce = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_update);
    WidgetsBinding.instance.addPostFrameCallback((_) => _update());
  }

  @override
  void dispose() {
    _controller.dispose();
    _nudge.dispose();
    super.dispose();
  }

  void _update() {
    if (!mounted || !_controller.hasClients) return;
    final p = _controller.position;
    final left = p.pixels > 4;
    final right = p.pixels < p.maxScrollExtent - 4;
    final scrolled = _scrolledOnce || p.pixels > 20;
    if (left != _canLeft || right != _canRight || scrolled != _scrolledOnce) {
      setState(() {
        _canLeft = left;
        _canRight = right;
        _scrolledOnce = scrolled;
      });
      if (scrolled && _nudge.isAnimating) _nudge.stop();
    }
  }

  void _scrollBy(double direction) {
    if (!_controller.hasClients) return;
    final p = _controller.position;
    final target = (p.pixels + direction * p.viewportDimension * 0.8).clamp(0.0, p.maxScrollExtent);
    _controller.animateTo(target, duration: const Duration(milliseconds: 450), curve: Curves.easeOutCubic);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      child: NotificationListener<ScrollMetricsNotification>(
        // list size changed (new products / window resized) -> re-check arrows
        onNotification: (_) {
          WidgetsBinding.instance.addPostFrameCallback((_) => _update());
          return false;
        },
        child: Stack(children: [
          ListView.separated(
            controller: _controller,
            scrollDirection: Axis.horizontal,
            padding: widget.padding,
            itemCount: widget.itemCount,
            separatorBuilder: (_, _) => SizedBox(width: widget.spacing),
            itemBuilder: widget.itemBuilder,
          ),
          Positioned(
            left: 4,
            top: widget.arrowTop,
            bottom: 0,
            child: _Arrow(
              visible: _canLeft,
              icon: Icons.chevron_left_rounded,
              onTap: () => _scrollBy(-1),
            ),
          ),
          Positioned(
            right: 4,
            top: widget.arrowTop,
            bottom: 0,
            child: AnimatedBuilder(
              animation: _nudge,
              builder: (_, child) => Transform.translate(
                offset: Offset(_scrolledOnce ? 0 : 5 * Curves.easeInOut.transform(_nudge.value), 0),
                child: child,
              ),
              child: _Arrow(
                visible: _canRight,
                icon: Icons.chevron_right_rounded,
                onTap: () => _scrollBy(1),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class _Arrow extends StatelessWidget {
  final bool visible;
  final IconData icon;
  final VoidCallback onTap;
  const _Arrow({required this.visible, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) => Center(
        child: IgnorePointer(
          ignoring: !visible,
          child: AnimatedOpacity(
            opacity: visible ? 1 : 0,
            duration: const Duration(milliseconds: 200),
            child: Material(
              color: AppColors.surface,
              shape: const CircleBorder(),
              elevation: 4,
              shadowColor: Colors.black.withValues(alpha: 0.3),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onTap,
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.pink.withValues(alpha: 0.5), width: 1.5),
                  ),
                  child: Icon(icon, color: AppColors.pink, size: 26),
                ),
              ),
            ),
          ),
        ),
      );
}
