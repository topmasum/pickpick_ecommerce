import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../services/settings_service.dart';
import 'admin_shell.dart';

class DeliverySettingsScreen extends StatefulWidget {
  const DeliverySettingsScreen({super.key});

  @override
  State<DeliverySettingsScreen> createState() => _DeliverySettingsScreenState();
}

class _DeliverySettingsScreenState extends State<DeliverySettingsScreen> {
  final _service = SettingsService();
  final _form = GlobalKey<FormState>();
  final _inside = TextEditingController();
  final _outside = TextEditingController();
  bool _loaded = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _service.watchDelivery().first.then((d) {
      if (!mounted) return;
      setState(() {
        if (d != null) {
          _inside.text = _fmt(d.insideDhaka);
          _outside.text = _fmt(d.outsideDhaka);
        }
        _loaded = true;
      });
    });
  }

  String _fmt(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toString();

  @override
  void dispose() {
    _inside.dispose();
    _outside.dispose();
    super.dispose();
  }

  String? _validate(String? v) {
    final n = double.tryParse(v?.trim() ?? '');
    if (n == null || n < 0) return 'Enter an amount';
    return null;
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await _service.saveDelivery(
        insideDhaka: double.parse(_inside.text.trim()),
        outsideDhaka: double.parse(_outside.text.trim()),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Delivery charges saved')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not save: $e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final formatters = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))];
    return Scaffold(
      body: ListView(
        children: [
          const AdminPageHeader(title: 'Delivery charges'),
          if (!_loaded)
            const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()))
          else
            Align(
              alignment: Alignment.topLeft,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Form(
                    key: _form,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          controller: _inside,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          inputFormatters: formatters,
                          decoration: const InputDecoration(labelText: 'Inside Dhaka (৳)'),
                          validator: _validate,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _outside,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          inputFormatters: formatters,
                          decoration: const InputDecoration(labelText: 'Outside Dhaka (৳)'),
                          validator: _validate,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Customers pick the zone at checkout. New orders use these amounts.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 20),
                        FilledButton(
                          onPressed: _saving ? null : _save,
                          child: _saving
                              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                              : const Text('Save'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}