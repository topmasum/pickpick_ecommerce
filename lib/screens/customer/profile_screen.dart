import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../core/utils/formatters.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../services/auth_service.dart';
import '../../widgets/shop_app_bar.dart';
import '../../widgets/ui_kit.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  bool _filled = false;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save(String uid) async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await context.read<AuthService>().updateProfile(
            uid: uid,
            name: _name.text,
            phone: _phone.text.replaceAll(' ', ''),
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile saved')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not save: ${cleanError(e)}')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final profile = auth.profile;

    if (profile != null && !_filled) {
      _filled = true;
      _name.text = profile.name;
      _phone.text = profile.phone;
    }

    final initials = (profile?.name.trim().isNotEmpty ?? false)
        ? profile!.name.trim().split(RegExp(r'\s+')).take(2).map((w) => w.characters.first.toUpperCase()).join()
        : '🙂';

    return Scaffold(
      appBar: const ShopAppBar(title: 'My account'),
      body: profile == null
          ? const Center(child: CircularProgressIndicator())
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    // Gradient profile header
                    FadeSlideIn(
                      child: Container(
                        padding: const EdgeInsets.all(22),
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          gradient: AppGradients.brand,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: AppShadows.glow,
                        ),
                        child: Row(children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withValues(alpha: 0.2),
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            alignment: Alignment.center,
                            child: Text(initials,
                                style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900)),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(profile.name.isEmpty ? 'Hello!' : 'Hi, ${profile.name.split(' ').first}!',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900)),
                              const SizedBox(height: 2),
                              // long emails shrink to one line instead of breaking mid-word
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(profile.email, maxLines: 1, style: const TextStyle(color: Colors.white70)),
                              ),
                              if (auth.isAdmin) ...[
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
                                  child: const Text('ADMIN',
                                      style: TextStyle(color: AppColors.pink, fontWeight: FontWeight.w900, fontSize: 11)),
                                ),
                              ],
                            ]),
                          ),
                        ]),
                      ),
                    ),
                    FadeSlideIn(
                      delay: const Duration(milliseconds: 80),
                      child: Row(children: [
                        Expanded(
                          child: _QuickTile(
                            icon: Icons.receipt_long_rounded,
                            label: 'My orders',
                            onTap: () => context.push('/orders'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _QuickTile(
                            icon: Icons.shopping_bag_rounded,
                            label: 'My cart',
                            onTap: () => context.push('/cart'),
                          ),
                        ),
                        if (auth.isAdmin) ...[
                          const SizedBox(width: 12),
                          Expanded(
                            child: _QuickTile(
                              icon: Icons.admin_panel_settings_rounded,
                              label: 'Admin',
                              onTap: () => context.go('/admin'),
                            ),
                          ),
                        ],
                      ]),
                    ),
                    const SizedBox(height: 16),
                    FadeSlideIn(
                      delay: const Duration(milliseconds: 160),
                      child: SoftCard(
                        padding: const EdgeInsets.all(20),
                        child: Form(
                          key: _form,
                          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                            const IconTitle(icon: Icons.edit_rounded, title: 'Personal details'),
                            TextFormField(
                              controller: _name,
                              textCapitalization: TextCapitalization.words,
                              decoration:
                                  const InputDecoration(labelText: 'Name', prefixIcon: Icon(Icons.person_outline_rounded)),
                              validator: (v) => (v == null || v.trim().length < 2) ? 'Enter your name' : null,
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _phone,
                              keyboardType: TextInputType.phone,
                              decoration:
                                  const InputDecoration(labelText: 'Mobile number', prefixIcon: Icon(Icons.phone_rounded)),
                              validator: (v) {
                                final t = (v ?? '').replaceAll(' ', '');
                                if (t.isEmpty) return null; // optional here; required at checkout
                                return bdPhone.hasMatch(t) ? null : 'Enter a valid BD mobile number';
                              },
                            ),
                            const SizedBox(height: 18),
                            GradientButton(
                              label: 'Save changes',
                              icon: Icons.check_rounded,
                              loading: _saving,
                              onPressed: () => _save(profile.uid),
                            ),
                          ]),
                        ),
                      ),
                    ),
                    FadeSlideIn(
                      delay: const Duration(milliseconds: 200),
                      child: SoftCard(
                        padding: const EdgeInsets.all(20),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          const IconTitle(icon: Icons.palette_rounded, title: 'Appearance'),
                          LayoutBuilder(builder: (context, c) {
                            // narrow card: text only (icons made the labels wrap letter by letter)
                            final showIcons = c.maxWidth >= 330;
                            return SegmentedButton<ThemeMode>(
                              showSelectedIcon: false,
                              style: const ButtonStyle(
                                visualDensity: VisualDensity.compact,
                                padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 6)),
                              ),
                              segments: [
                                for (final m in ThemeMode.values)
                                  ButtonSegment(
                                    value: m,
                                    icon: showIcons ? Icon(ThemeProvider.icon(m), size: 18) : null,
                                    label: Text(ThemeProvider.label(m), maxLines: 1, softWrap: false),
                                  ),
                              ],
                              selected: {context.watch<ThemeProvider>().mode},
                              onSelectionChanged: (v) => context.read<ThemeProvider>().setMode(v.first),
                            );
                          }),
                          const SizedBox(height: 8),
                          Text('System follows your phone\'s light or dark setting.',
                              style: TextStyle(color: AppColors.muted, fontSize: 12.5)),
                        ]),
                      ),
                    ),
                    FadeSlideIn(
                      delay: const Duration(milliseconds: 240),
                      child: SoftCard(
                        padding: EdgeInsets.zero,
                        onTap: () async {
                          final service = context.read<AuthService>();
                          context.go('/');
                          await service.signOut();
                        },
                        child: const ListTile(
                          leading: Icon(Icons.logout_rounded, color: AppColors.pink),
                          title: Text('Log out', style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.pink)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _QuickTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _QuickTile({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => HoverLift(
        child: SoftCard(
          margin: EdgeInsets.zero,
          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
          onTap: onTap,
          child: Column(children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(gradient: AppGradients.brand, borderRadius: BorderRadius.circular(14)),
              child: Icon(icon, color: Colors.white),
            ),
            const SizedBox(height: 8),
            Text(label, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
          ]),
        ),
      );
}
