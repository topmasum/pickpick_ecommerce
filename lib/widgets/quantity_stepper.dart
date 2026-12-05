import 'package:flutter/material.dart';
import '../core/theme.dart';

/// − 2 + pill with gradient round buttons
class QuantityStepper extends StatelessWidget {
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;
  final bool compact; // smaller buttons for tight spaces (cart on small phones)

  const QuantityStepper({
    super.key,
    required this.value,
    this.min = 1,
    required this.max,
    required this.onChanged,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final b = compact ? 28.0 : 32.0;
    Widget btn(IconData icon, VoidCallback? onTap) => Material(
          color: Colors.transparent,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: Ink(
              width: b,
              height: b,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: onTap == null ? null : AppGradients.brand,
                color: onTap == null ? AppColors.border : null,
              ),
              child: Icon(icon, size: compact ? 16 : 18, color: Colors.white),
            ),
          ),
        );

    return Container(
      padding: EdgeInsets.all(compact ? 3 : 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceTint,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          btn(Icons.remove_rounded, value > min ? () => onChanged(value - 1) : null),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
            child: SizedBox(
              key: ValueKey(value),
              width: compact ? 28 : 36,
              child: Text('$value',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
            ),
          ),
          btn(Icons.add_rounded, value < max ? () => onChanged(value + 1) : null),
        ],
      ),
    );
  }
}
