import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'core/constants.dart';
import 'core/router.dart';
import 'core/theme.dart';
import 'providers/auth_provider.dart';
import 'providers/theme_provider.dart';

class ShopApp extends StatefulWidget {
  const ShopApp({super.key});

  @override
  State<ShopApp> createState() => _ShopAppState();
}

class _ShopAppState extends State<ShopApp> with WidgetsBindingObserver {
  late final GoRouter _router;
  bool? _lastDark;

  @override
  void initState() {
    super.initState();
    _router = buildRouter(context.read<AuthProvider>()); // create once
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Phone switched between light and dark (matters when the setting is "System")
  @override
  void didChangePlatformBrightness() => setState(() {});

  /// Many widgets read AppColors directly instead of Theme.of(context), so after a
  /// light/dark switch every widget is asked to rebuild once with the new colors.
  void _rebuildEverything() {
    void mark(Element e) {
      e.markNeedsBuild();
      e.visitChildren(mark);
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) (context as Element).visitChildren(mark);
    });
  }

  @override
  Widget build(BuildContext context) {
    final mode = context.watch<ThemeProvider>().mode;
    final systemDark = WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark;
    final dark = mode == ThemeMode.dark || (mode == ThemeMode.system && systemDark);

    AppColors.isDark = dark; // must be set before anything below builds
    if (_lastDark != null && _lastDark != dark) _rebuildEverything();
    _lastDark = dark;

    return MaterialApp.router(
      title: AppInfo.name,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(dark),
      themeAnimationDuration: Duration.zero, // colors from AppColors can't animate, so switch instantly
      routerConfig: _router,
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        final w = mq.size.width;
        // small phones: shrink all text a little so titles and labels fit
        final factor = w < 360 ? 0.88 : (w < 400 ? 0.94 : 1.0);
        final userScale = mq.textScaler.scale(1); // the phone's own font-size setting
        return MediaQuery(
          data: mq.copyWith(textScaler: TextScaler.linear((userScale * factor).clamp(0.8, 1.3))),
          child: child!,
        );
      },
    );
  }
}
