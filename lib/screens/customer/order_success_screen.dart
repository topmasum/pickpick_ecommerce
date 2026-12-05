import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/order.dart';
import '../../services/order_services.dart';
import '../../widgets/ui_kit.dart';

class OrderSuccessScreen extends StatefulWidget {
  final String orderId;
  const OrderSuccessScreen({super.key, required this.orderId});

  @override
  State<OrderSuccessScreen> createState() => _OrderSuccessScreenState();
}

class _OrderSuccessScreenState extends State<OrderSuccessScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _anim =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..forward();
  late final Stream<ShopOrder?> _stream = OrderService().watchOrder(widget.orderId);

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shortId = widget.orderId.substring(0, 8).toUpperCase();
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppGradients.brand),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: StreamBuilder<ShopOrder?>(
                  stream: _stream,
                  builder: (context, snap) {
                    final order = snap.data;
                    return Column(mainAxisSize: MainAxisSize.min, children: [
                      // Bouncing check mark
                      ScaleTransition(
                        scale: CurvedAnimation(parent: _anim, curve: Curves.elasticOut),
                        child: Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 30, offset: const Offset(0, 10)),
                            ],
                          ),
                          child: ShaderMask(
                            shaderCallback: (r) => AppGradients.pink.createShader(r),
                            child: const Icon(Icons.check_rounded, size: 76, color: Colors.white),
                          ),
                        ),
                      ),
                      const SizedBox(height: 26),
                      const FadeSlideIn(
                        delay: Duration(milliseconds: 300),
                        child: Text('Order placed! 🎉',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900)),
                      ),
                      const SizedBox(height: 8),
                      FadeSlideIn(
                        delay: const Duration(milliseconds: 400),
                        child: Text('Order #$shortId',
                            style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w700, fontSize: 16)),
                      ),
                      const SizedBox(height: 24),
                      FadeSlideIn(
                        delay: const Duration(milliseconds: 500),
                        child: Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
                          child: Column(children: [
                            if (order != null) ...[
                              const Text('Total to pay on delivery', style: TextStyle(color: AppColors.muted)),
                              const SizedBox(height: 4),
                              GradientText(taka(order.total),
                                  gradient: AppGradients.pink,
                                  style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900)),
                              const SizedBox(height: 12),
                              Row(children: [
                                const Icon(Icons.phone_in_talk_rounded, color: AppColors.violet),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text('We will call ${order.shipping.phone} to confirm your order.',
                                      style: const TextStyle(fontWeight: FontWeight.w600)),
                                ),
                              ]),
                              const SizedBox(height: 18),
                            ],
                            GradientButton(
                              label: 'Track my order',
                              icon: Icons.receipt_long_rounded,
                              onPressed: () => context.go('/orders'),
                            ),
                            const SizedBox(height: 8),
                            TextButton(onPressed: () => context.go('/'), child: const Text('Continue shopping')),
                          ]),
                        ),
                      ),
                    ]);
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
