import 'dart:async';

import 'package:flutter/material.dart';

import '../services/banner_service.dart';

const bundledBanners = <String>[
  'assets/ui/banner_club.jpg',
  'assets/ui/banner_athar.jpg',
  'assets/ui/banner_vip.jpg',
  'assets/ui/banner_branches.jpg',
];

class _Slide {
  const _Slide({this.url, this.asset});

  final String? url;
  final String? asset;
}

class BannerCarousel extends StatefulWidget {
  const BannerCarousel({super.key, this.service});

  final BannerService? service;

  @override
  State<BannerCarousel> createState() => _BannerCarouselState();
}

class _BannerCarouselState extends State<BannerCarousel> {
  late final BannerService _service = widget.service ?? BannerService();
  final PageController _controller = PageController();

  Timer? _timer;
  List<_Slide> _slides = const <_Slide>[];
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _slides = bundledBanners
        .map((asset) => _Slide(asset: asset))
        .toList(growable: false);
    _load();
  }

  Future<void> _load() async {
    final remote = await _service.load();
    if (!mounted) return;
    if (remote.isEmpty) {
      _startTimer();
      return;
    }
    setState(() {
      _slides = remote
          .map((slide) => _Slide(url: slide.url))
          .toList(growable: false);
      _index = 0;
    });
    if (_controller.hasClients) {
      _controller.jumpToPage(0);
    }
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    if (_slides.length < 2) return;
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || !_controller.hasClients) return;
      final next = (_index + 1) % _slides.length;
      _controller.animateToPage(
        next,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Widget _slideImage(_Slide slide) {
    if (slide.asset != null) {
      return Image.asset(slide.asset!, fit: BoxFit.cover);
    }
    return Image.network(
      slide.url ?? '',
      fit: BoxFit.cover,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return const ColoredBox(
          color: Color(0xFFF5F0E6),
          child: Center(
            child: SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        );
      },
      errorBuilder: (context, error, stackTrace) {
        return const ColoredBox(color: Color(0xFFF5F0E6));
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_slides.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        children: [
          AspectRatio(
            aspectRatio: 1.6,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Listener(
                onPointerDown: (_) => _timer?.cancel(),
                onPointerUp: (_) => _startTimer(),
                onPointerCancel: (_) => _startTimer(),
                child: PageView.builder(
                  controller: _controller,
                  itemCount: _slides.length,
                  onPageChanged: (value) => setState(() => _index = value),
                  itemBuilder: (context, i) => _slideImage(_slides[i]),
                ),
              ),
            ),
          ),
          if (_slides.length > 1) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _slides.length; i++)
                  Container(
                    width: 7,
                    height: 7,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: i == _index
                          ? const Color(0xFF10213D)
                          : const Color(0xFFD9D2C4),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
