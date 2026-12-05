import 'package:flutter/material.dart';
import '../core/theme.dart';

/// Shared "bold & colorful" building blocks used by customer and admin screens.

/// Screen size helpers so every screen uses the same breakpoints.
class Screen {
  /// Phones (portrait)
  static bool isPhone(BuildContext c) => MediaQuery.sizeOf(c).width < 600;

  /// Laptop / desktop web
  static bool isWide(BuildContext c) => MediaQuery.sizeOf(c).width >= 900;

  /// Width for a dialog's content: full width on phones, [max] on bigger screens
  static double dialogWidth(BuildContext c, {double max = 420}) => isPhone(c) ? double.maxFinite : max;
}

/// Pill button with the brand gradient, a glow and a press-down animation.
class GradientButton extends StatefulWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool loading;
  final Gradient gradient;
  final double height;

  const GradientButton({
    super.key,
    required this.label,
    this.icon,
    required this.onPressed,
    this.loading = false,
    this.gradient = AppGradients.brand,
    this.height = 52,
  });

  @override
  State<GradientButton> createState() => _GradientButtonState();
}

class _GradientButtonState extends State<GradientButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null && !widget.loading;
    return AnimatedScale(
      scale: _down ? 0.97 : 1,
      duration: const Duration(milliseconds: 120),
      child: AnimatedOpacity(
        opacity: enabled || widget.loading ? 1 : 0.45,
        duration: const Duration(milliseconds: 200),
        child: Container(
          height: widget.height,
          decoration: BoxDecoration(
            gradient: widget.gradient,
            borderRadius: BorderRadius.circular(16),
            boxShadow: enabled ? AppShadows.glow : null,
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: enabled ? widget.onPressed : null,
              onHighlightChanged: (v) => setState(() => _down = v),
              child: Center(
                child: widget.loading
                    ? const SizedBox(
                        width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                    : Row(mainAxisSize: MainAxisSize.min, children: [
                        if (widget.icon != null) ...[
                          Icon(widget.icon, color: Colors.white, size: 20),
                          const SizedBox(width: 8),
                        ],
                        Flexible(
                          child: Text(
                            widget.label,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15),
                          ),
                        ),
                      ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Fades + slides its child in once, after [delay]. Use an index-based delay
/// for a staggered "cards popping in" effect.
class FadeSlideIn extends StatefulWidget {
  final Widget child;
  final Duration delay;
  final Offset from;

  const FadeSlideIn({super.key, required this.child, this.delay = Duration.zero, this.from = const Offset(0, 0.08)});

  /// Delay for item [i] in a list, capped so long lists don't wait forever.
  static Duration stagger(int i) => Duration(milliseconds: 40 * (i > 12 ? 12 : i));

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn> {
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(widget.delay, () {
      if (mounted) setState(() => _visible = true);
    });
  }

  @override
  Widget build(BuildContext context) => AnimatedSlide(
        offset: _visible ? Offset.zero : widget.from,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
        child: AnimatedOpacity(
          opacity: _visible ? 1 : 0,
          duration: const Duration(milliseconds: 420),
          child: widget.child,
        ),
      );
}

/// Lifts and slightly enlarges its child when the mouse hovers (web/desktop).
class HoverLift extends StatefulWidget {
  final Widget child;
  final double scale;
  const HoverLift({super.key, required this.child, this.scale = 1.03});

  @override
  State<HoverLift> createState() => _HoverLiftState();
}

class _HoverLiftState extends State<HoverLift> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) => MouseRegion(
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: AnimatedScale(
          scale: _hover ? widget.scale : 1,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          child: AnimatedSlide(
            offset: _hover ? const Offset(0, -0.015) : Offset.zero,
            duration: const Duration(milliseconds: 180),
            child: widget.child,
          ),
        ),
      );
}

/// Section title with an optional "See all" link, e.g. "New arrivals   See all →"
class SectionHeader extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;
  final EdgeInsets padding;

  const SectionHeader({
    super.key,
    required this.title,
    this.action,
    this.onAction,
    this.padding = const EdgeInsets.fromLTRB(16, 22, 8, 10),
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: padding,
        child: Row(children: [
          Container(
            width: 5,
            height: 22,
            decoration: BoxDecoration(gradient: AppGradients.pink, borderRadius: BorderRadius.circular(4)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(title,
                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: AppColors.text)),
          ),
          if (action != null)
            TextButton(
              onPressed: onAction,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(action!),
                const SizedBox(width: 2),
                const Icon(Icons.arrow_forward_rounded, size: 16),
              ]),
            ),
        ]),
      );
}

/// White rounded card with the soft purple shadow
class SoftCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final EdgeInsets margin;
  final VoidCallback? onTap;

  const SoftCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin = const EdgeInsets.only(bottom: 14),
    this.onTap,
  });

  @override
  Widget build(BuildContext context) => Container(
        margin: margin,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppTheme.radius),
          boxShadow: AppShadows.card,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppTheme.radius),
            onTap: onTap,
            child: Padding(padding: padding, child: child),
          ),
        ),
      );
}

/// Card with a colored icon bubble + title, used for checkout/profile sections
class IconTitle extends StatelessWidget {
  final IconData icon;
  final String title;
  const IconTitle({super.key, required this.icon, required this.title});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(gradient: AppGradients.brand, borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        ]),
      );
}

/// Big friendly empty state (empty cart, no orders, ...)
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyState({super.key, required this.icon, required this.title, this.message, this.actionLabel, this.onAction});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: FadeSlideIn(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: 110,
                height: 110,
                decoration: const BoxDecoration(gradient: AppGradients.soft, shape: BoxShape.circle),
                child: ShaderMask(
                  shaderCallback: (r) => AppGradients.brand.createShader(r),
                  child: Icon(icon, size: 54, color: Colors.white),
                ),
              ),
              const SizedBox(height: 20),
              Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
              if (message != null) ...[
                const SizedBox(height: 8),
                Text(message!, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted)),
              ],
              if (actionLabel != null) ...[
                const SizedBox(height: 22),
                SizedBox(width: 220, child: GradientButton(label: actionLabel!, onPressed: onAction)),
              ],
            ]),
          ),
        ),
      );
}

/// Gradient text (for prices and headings)
class GradientText extends StatelessWidget {
  final String text;
  final TextStyle style;
  final Gradient gradient;
  const GradientText(this.text, {super.key, required this.style, this.gradient = AppGradients.brand});

  @override
  Widget build(BuildContext context) => ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (r) => gradient.createShader(Rect.fromLTWH(0, 0, r.width, r.height)),
        child: Text(text, style: style),
      );
}
