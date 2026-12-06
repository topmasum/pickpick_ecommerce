import 'dart:async';
import 'dart:ui' show ImageFilter;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../core/theme.dart';
import '../models/promo_banner.dart';
import '../services/cloudinary_services.dart';

/// Auto-playing hero banner carousel with peeking neighbours and animated dots.
class BannerSlider extends StatefulWidget {
  final List<PromoBanner> banners;
  const BannerSlider({super.key, required this.banners});

  @override
  State<BannerSlider> createState() => _BannerSliderState();
}

class _BannerSliderState extends State<BannerSlider> {
  late final PageController _controller;
  Timer? _timer;
  int _index = 0;
  bool _paused = false;

  int get _count => widget.banners.length;

  @override
  void initState() {
    super.initState();
    _controller = PageController(viewportFraction: 0.92);
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || _paused || _count < 2 || !_controller.hasClients) return;
      _controller.animateToPage((_index + 1) % _count,
          duration: const Duration(milliseconds: 600), curve: Curves.easeInOutCubic);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_count == 0) return const SizedBox.shrink();
    final width = MediaQuery.sizeOf(context).width;
    // Phones get a taller banner (about 5:3) so the picture and text aren't squeezed;
    // tablets / web keep a wide banner.
    // Big screens: a bit taller (max 560 px); the whole picture is shown there (see _Slide).
    final height = width < 600 ? (width * 0.62).clamp(210.0, 330.0) : (width * 0.34).clamp(280.0, 560.0);

    return Column(children: [
      SizedBox(
        height: height,
        child: MouseRegion(
          onEnter: (_) => _paused = true,
          onExit: (_) => _paused = false,
          child: Listener(
            onPointerDown: (_) => _paused = true,
            onPointerUp: (_) => _paused = false,
            child: ScrollConfiguration(
              behavior: ScrollConfiguration.of(context).copyWith(dragDevices: {
                PointerDeviceKind.touch,
                PointerDeviceKind.mouse,
                PointerDeviceKind.trackpad,
              }),
              child: PageView.builder(
                controller: _controller,
                itemCount: _count,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (context, i) {
                  final b = widget.banners[i];
                  return AnimatedBuilder(
                    animation: _controller,
                    builder: (context, child) {
                      // Neighbouring slides shrink a little: a nice depth effect
                      double page = _index.toDouble();
                      if (_controller.hasClients && _controller.position.haveDimensions) {
                        page = _controller.page ?? page;
                      }
                      final scale = (1 - (page - i).abs() * 0.08).clamp(0.9, 1.0);
                      return Transform.scale(scale: scale, child: child);
                    },
                    child: _Slide(banner: b),
                  );
                },
              ),
            ),
          ),
        ),
      ),
      if (_count > 1)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 0; i < _count; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == _index ? 24 : 8,
                height: 8,
                decoration: BoxDecoration(
                  gradient: i == _index ? AppGradients.pink : null,
                  color: i == _index ? null : AppColors.border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
          ]),
        ),
    ]);
  }
}

class _Slide extends StatelessWidget {
  final PromoBanner banner;
  const _Slide({required this.banner});

  @override
  Widget build(BuildContext context) {
    final phone = MediaQuery.sizeOf(context).width < 600;
    final hasText = banner.title.isNotEmpty || banner.subtitle.isNotEmpty;
    final linked = banner.categoryId.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: GestureDetector(
        onTap: linked ? () => context.push('/category/${banner.categoryId}') : null,
        child: Container(
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(24), boxShadow: AppShadows.card),
          clipBehavior: Clip.antiAlias,
          child: Stack(fit: StackFit.expand, children: [
            if (phone)
              // phones: fill the card (banner shape is close to the picture shape)
              CachedNetworkImage(
                imageUrl: CloudinaryService.thumb(banner.image, width: 1600),
                fit: BoxFit.cover,
                placeholder: (_, _) => Container(decoration: const BoxDecoration(gradient: AppGradients.brand)),
                errorWidget: (_, _, _) => Container(decoration: const BoxDecoration(gradient: AppGradients.brand)),
              )
            else ...[
              // big screens: the card is much wider than the picture, so "cover" cut off the
              // top and bottom. Show the WHOLE picture in the middle and fill the sides with
              // a blurred, darkened copy of the same picture.
              ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                child: CachedNetworkImage(
                  imageUrl: CloudinaryService.thumb(banner.image, width: 800),
                  fit: BoxFit.cover,
                  placeholder: (_, _) => Container(decoration: const BoxDecoration(gradient: AppGradients.brand)),
                  errorWidget: (_, _, _) => Container(decoration: const BoxDecoration(gradient: AppGradients.brand)),
                ),
              ),
              Container(color: Colors.black.withValues(alpha: 0.25)),
              CachedNetworkImage(
                imageUrl: CloudinaryService.thumb(banner.image, width: 2000),
                fit: BoxFit.contain,
                placeholder: (_, _) => const SizedBox.shrink(),
                errorWidget: (_, _, _) => const SizedBox.shrink(),
              ),
            ],
            if (hasText) Container(decoration: const BoxDecoration(gradient: AppGradients.photoShade)),
            if (hasText)
              Positioned(
                left: phone ? 14 : 24,
                right: phone ? 14 : 24,
                bottom: phone ? 12 : 22,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (banner.title.isNotEmpty)
                    Text(banner.title,
                        maxLines: phone ? 1 : 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: Colors.white, fontSize: phone ? 18 : 28, fontWeight: FontWeight.w900, height: 1.1)),
                  if (banner.subtitle.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(banner.subtitle,
                        maxLines: phone ? 1 : 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white70, fontSize: 14)),
                  ],
                  if (linked) ...[
                    SizedBox(height: phone ? 6 : 12),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: phone ? 12 : 18, vertical: phone ? 5 : 9),
                      decoration: BoxDecoration(gradient: AppGradients.pink, borderRadius: BorderRadius.circular(20)),
                      child: const Text('Shop now',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
                    ),
                  ],
                ]),
              ),
          ]),
        ),
      ),
    );
  }
}
