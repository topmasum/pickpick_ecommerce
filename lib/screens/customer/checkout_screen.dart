import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/order.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cart_provider.dart';
import '../../services/order_services.dart';
import '../../services/settings_service.dart';
import '../../widgets/shop_app_bar.dart';
import '../../widgets/ui_kit.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _city = TextEditingController();
  final _deliveryStream = SettingsService().watchDelivery();
  String _zone = DeliveryZone.insideDhaka;
  bool _placing = false;
  bool _prefilled = false;
  String? _error;

  /// Fill the form from the profile once it has loaded
  void _prefill(AuthProvider auth) {
    final profile = auth.profile;
    if (_prefilled || profile == null) return;
    _prefilled = true;
    _name.text = profile.name;
    _phone.text = profile.phone;
    if (profile.addresses.isNotEmpty) {
      final a = profile.addresses.first;
      if (a.name.isNotEmpty) _name.text = a.name;
      if (a.phone.isNotEmpty) _phone.text = a.phone;
      _address.text = a.address;
      _city.text = a.city;
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _phone, _address, _city]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _placeOrder() async {
    setState(() => _error = null);
    if (!_form.currentState!.validate()) return;

    final cart = context.read<CartProvider>();
    final uid = context.read<AuthProvider>().user!.uid;
    final shipping = ShippingAddress(
      name: _name.text.trim(),
      phone: _phone.text.replaceAll(' ', ''),
      address: _address.text.trim(),
      city: _city.text.trim(),
    );

    setState(() => _placing = true);
    try {
      final orderId = await OrderService().placeOrder(
        items: cart.toOrderItems(),
        shipping: shipping,
        deliveryZone: _zone,
      );
      // Remember the address for next time (not critical if it fails)
      FirebaseFirestore.instance
          .collection(Col.users)
          .doc(uid)
          .update({'addresses': [shipping.toMap()]}).catchError((_) {});
      cart.clear();
      if (mounted) context.go('/order-success/$orderId');
    } catch (e) {
      if (mounted) setState(() => _error = cleanError(e));
    } finally {
      if (mounted) setState(() => _placing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    _prefill(context.watch<AuthProvider>());

    if (cart.isEmpty && !_placing) {
      return Scaffold(
        appBar: const ShopAppBar(title: 'Checkout'),
        body: EmptyState(
          icon: Icons.shopping_bag_outlined,
          title: 'Your cart is empty',
          actionLabel: 'Go shopping',
          onAction: () => context.go('/'),
        ),
      );
    }

    return Scaffold(
      appBar: const ShopAppBar(title: 'Checkout', showCart: false),
      body: StreamBuilder<DeliveryCharges?>(
        stream: _deliveryStream,
        builder: (context, snap) {
          final charges = snap.data;
          final delivery = charges?.forZone(_zone);
          final total = cart.subtotal + (delivery ?? 0);

          return Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 660),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const _Steps(),
                        const SizedBox(height: 18),
                        FadeSlideIn(
                          child: SoftCard(
                            padding: const EdgeInsets.all(20),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                              const IconTitle(icon: Icons.location_on_rounded, title: 'Delivery address'),
                              TextFormField(
                                controller: _name,
                                textCapitalization: TextCapitalization.words,
                                decoration: const InputDecoration(
                                    labelText: 'Full name', prefixIcon: Icon(Icons.person_outline_rounded)),
                                validator: (v) => (v == null || v.trim().length < 2) ? 'Enter your name' : null,
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _phone,
                                keyboardType: TextInputType.phone,
                                decoration: const InputDecoration(
                                    labelText: 'Mobile number',
                                    hintText: '01XXXXXXXXX',
                                    prefixIcon: Icon(Icons.phone_rounded)),
                                validator: (v) => (v == null || !bdPhone.hasMatch(v.replaceAll(' ', '')))
                                    ? 'Enter a valid BD mobile number'
                                    : null,
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _address,
                                minLines: 2,
                                maxLines: 4,
                                decoration: const InputDecoration(
                                  labelText: 'Full address',
                                  hintText: 'House, road, area',
                                  alignLabelWithHint: true,
                                  prefixIcon: Icon(Icons.home_outlined),
                                ),
                                validator: (v) =>
                                    (v == null || v.trim().length < 8) ? 'Enter your full address' : null,
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _city,
                                textCapitalization: TextCapitalization.words,
                                decoration: const InputDecoration(
                                    labelText: 'City / District', prefixIcon: Icon(Icons.location_city_rounded)),
                                validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                              ),
                            ]),
                          ),
                        ),
                        FadeSlideIn(
                          delay: const Duration(milliseconds: 80),
                          child: SoftCard(
                            padding: const EdgeInsets.all(20),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                              const IconTitle(icon: Icons.local_shipping_rounded, title: 'Delivery area'),
                              Row(children: [
                                for (final z in [DeliveryZone.insideDhaka, DeliveryZone.outsideDhaka]) ...[
                                  Expanded(
                                    child: _ZoneCard(
                                      label: DeliveryZone.labels[z]!,
                                      price: charges == null ? '…' : taka(charges.forZone(z)),
                                      icon: z == DeliveryZone.insideDhaka
                                          ? Icons.location_city_rounded
                                          : Icons.public_rounded,
                                      selected: _zone == z,
                                      onTap: () => setState(() => _zone = z),
                                    ),
                                  ),
                                  if (z == DeliveryZone.insideDhaka) const SizedBox(width: 12),
                                ],
                              ]),
                            ]),
                          ),
                        ),
                        FadeSlideIn(
                          delay: const Duration(milliseconds: 160),
                          child: SoftCard(
                            padding: const EdgeInsets.all(20),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                              const IconTitle(icon: Icons.receipt_long_rounded, title: 'Order summary'),
                              for (final i in cart.items)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Row(children: [
                                    Expanded(
                                      child: Text('${i.name} (${i.size}/${i.color}) × ${i.qty}',
                                          style: const TextStyle(fontWeight: FontWeight.w600)),
                                    ),
                                    Text(taka(i.lineTotal)),
                                  ]),
                                ),
                              const Divider(height: 24),
                              _row('Subtotal', taka(cart.subtotal)),
                              _row('Delivery', delivery == null ? '…' : taka(delivery)),
                              const SizedBox(height: 8),
                              Row(children: [
                                const Expanded(
                                    child: Text('Total', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18))),
                                GradientText(taka(total),
                                    gradient: AppGradients.pink,
                                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 24)),
                              ]),
                              const SizedBox(height: 14),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration:
                                    BoxDecoration(gradient: AppGradients.soft, borderRadius: BorderRadius.circular(14)),
                                child: Row(children: [
                                  const Icon(Icons.payments_rounded, color: AppColors.violet),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text('Cash on Delivery: pay ${taka(total)} when you receive your order.',
                                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                                  ),
                                ]),
                              ),
                            ]),
                          ),
                        ),
                        if (_error != null)
                          Container(
                            margin: const EdgeInsets.only(bottom: 14),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.red.shade50,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(children: [
                              Icon(Icons.error_outline_rounded, color: Colors.red.shade700),
                              const SizedBox(width: 10),
                              Expanded(child: Text(_error!, style: TextStyle(color: Colors.red.shade800))),
                            ]),
                          ),
                        GradientButton(
                          label: charges == null ? 'Delivery charges not set' : 'Place order · ${taka(total)}',
                          icon: Icons.check_circle_rounded,
                          loading: _placing,
                          height: 56,
                          onPressed: charges == null ? null : _placeOrder,
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _row(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [
          Expanded(child: Text(label, style: const TextStyle(color: AppColors.muted))),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
        ]),
      );
}

/// Cart → Details → Done progress indicator
class _Steps extends StatelessWidget {
  const _Steps();

  @override
  Widget build(BuildContext context) {
    Widget dot(String n, String label, bool active) => Column(children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: active ? AppGradients.brand : null,
              color: active ? null : const Color(0xFFE6DDF0),
            ),
            alignment: Alignment.center,
            child: Text(n, style: TextStyle(color: active ? Colors.white : AppColors.muted, fontWeight: FontWeight.w900)),
          ),
          const SizedBox(height: 4),
          Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: active ? AppColors.purple : AppColors.muted)),
        ]);
    Widget line(bool active) => Expanded(
          child: Container(
            height: 3,
            margin: const EdgeInsets.only(bottom: 18, left: 6, right: 6),
            decoration: BoxDecoration(
              gradient: active ? AppGradients.brand : null,
              color: active ? null : const Color(0xFFE6DDF0),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        );
    return Row(children: [
      dot('1', 'Cart', true),
      line(true),
      dot('2', 'Details', true),
      line(false),
      dot('3', 'Done', false),
    ]);
  }
}

/// Big selectable card for Inside / Outside Dhaka
class _ZoneCard extends StatelessWidget {
  final String label;
  final String price;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  const _ZoneCard({required this.label, required this.price, required this.icon, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: selected ? AppGradients.brand : null,
            color: selected ? null : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: selected ? Colors.transparent : const Color(0xFFE0D4EC), width: 1.5),
            boxShadow: selected ? AppShadows.glow : null,
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(icon, color: selected ? Colors.white : AppColors.violet),
              const Spacer(),
              Icon(selected ? Icons.check_circle_rounded : Icons.circle_outlined,
                  color: selected ? Colors.white : const Color(0xFFD0C2E0)),
            ]),
            const SizedBox(height: 10),
            Text(label,
                style: TextStyle(fontWeight: FontWeight.w800, color: selected ? Colors.white : AppColors.text)),
            Text(price,
                style: TextStyle(
                    fontWeight: FontWeight.w900, fontSize: 16, color: selected ? Colors.white : AppColors.pink)),
          ]),
        ),
      );
}
