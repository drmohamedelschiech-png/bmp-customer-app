import 'package:barcode/barcode.dart';
import 'package:barcode_widget/barcode_widget.dart';
import 'package:flutter/material.dart';

/// The id the build workflow gives the app
/// (`flutter create --org com.bmp.pharmacies --project-name bmp_customer_app`).
const String bmpAppPackage = 'com.bmp.pharmacies.bmp_customer_app';

/// Where a phone without the app lands when it scans the card back.
const String bmpAppDownloadUrl =
    'https://github.com/drmohamedelschiech-png/bmp-customer-app/releases/download/test-build/BMP-Customer-App.apk';

/// One code for both cases: a phone that has the app opens the customer's
/// card, a phone that does not falls back to the download page.
String bmpCardLink(String cardNumber) {
  final number = cardNumber.isEmpty ? 'BMP00000001' : cardNumber;
  final fallback = Uri.encodeComponent(bmpAppDownloadUrl);
  return 'intent://card/$number#Intent;scheme=bmp;'
      'package=$bmpAppPackage;S.browser_fallback_url=$fallback;end';
}

/// The club membership card, drawn to match his approved VIP artwork.
///
/// The card is laid out once at a fixed design size and scaled to fit the
/// space it is given, so the tier word, the number and the name never reflow
/// or get cramped on a narrow phone.
class BmpClubCard extends StatelessWidget {
  const BmpClubCard({
    super.key,
    required this.tier,
    required this.cardNumber,
    required this.fullName,
    this.branch = 'خسرو',
  });

  final String tier;
  final String cardNumber;
  final String fullName;
  final String branch;

  static const designWidth = 320.0;
  static const designHeight = 200.0;

  // Every colour below was sampled from his artwork
  // (470903-02683906.jpg), one set per tier.
  static const _silverNavy = [Color(0xFF081526), Color(0xFF192231)];
  static const _silverMetal = [
    Color(0xFFF2F9FF),
    Color(0xFF9FACBD),
    Color(0xFF6D7B88),
  ];
  static const _goldNavy = [Color(0xFF091426), Color(0xFF1A2940)];
  static const _goldMetal = [
    Color(0xFFFEF7C1),
    Color(0xFFE9C054),
    Color(0xFF9D6D25),
  ];
  static const _platinumNavy = [Color(0xFF031428), Color(0xFF102540)];
  static const _platinumMetal = [
    Color(0xFFEFFDFF),
    Color(0xFFB9BEC1),
    Color(0xFF5E7795),
  ];
  static const _red = Color(0xFFCB1927);
  static const _ink = Color(0xFF081526);

  List<Color> get _navy {
    switch (tier) {
      case 'فضي':
        return _silverNavy;
      case 'ذهبي':
        return _goldNavy;
      case 'بلاتيني':
        return _platinumNavy;
      default:
        return _silverNavy;
    }
  }

  List<Color> get _metal {
    switch (tier) {
      case 'فضي':
        return _silverMetal;
      case 'ذهبي':
        return _goldMetal;
      case 'بلاتيني':
        return _platinumMetal;
      default:
        return _silverMetal;
    }
  }

  String get _tierWord {
    switch (tier) {
      case 'فضي':
        return 'SILVER';
      case 'ذهبي':
        return 'GOLD';
      case 'بلاتيني':
        return 'PLATINUM';
      default:
        return 'MEMBER';
    }
  }

  int get _stars {
    switch (tier) {
      case 'فضي':
        return 2;
      case 'ذهبي':
        return 3;
      case 'بلاتيني':
        return 4;
      default:
        return 1;
    }
  }

  IconData get _crest => tier == 'بلاتيني'
      ? Icons.diamond_outlined
      : Icons.workspace_premium_outlined;

  String get _branchPhone =>
      branch == 'حيدر' ? '01550080997' : '01055595481';

  String get _branchAddress =>
      branch == 'حيدر' ? '٣٠ ش حيدر - حلوان' : '٤٧ ش خسرو - حلوان';

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: designWidth / designHeight,
      child: FittedBox(
        fit: BoxFit.contain,
        child: SizedBox(
          width: designWidth,
          height: designHeight,
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: _face(context),
          ),
        ),
      ),
    );
  }

  Widget _face(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(
          colors: _navy,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(painter: _SheenPainter(_metal)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _header(),
                  const SizedBox(height: 6),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(child: _memberPanel()),
                        const SizedBox(width: 8),
                        _tierBlock(),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  _bottomStrip(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'عائلتك الثانية',
              style: TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w800,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 3),
            Container(
              width: 40,
              height: 2.5,
              decoration: BoxDecoration(
                color: _red,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
        const SizedBox(width: 10),
        Container(
          width: 1,
          height: 22,
          color: Colors.white.withValues(alpha: .35),
        ),
        const Spacer(),
        const Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              'BMP',
              style: TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.2,
                height: 1,
              ),
            ),
            Text(
              'PHARMACIES',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 6.5,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.4,
                height: 1.3,
              ),
            ),
          ],
        ),
        const SizedBox(width: 6),
        _capsuleMark(),
      ],
    );
  }

  Widget _capsuleMark() {
    return Container(
      width: 15,
      height: 26,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _ink, width: 1.2),
      ),
      child: Column(
        children: [
          Container(
            height: 10,
            decoration: const BoxDecoration(
              color: _red,
              borderRadius: BorderRadius.vertical(top: Radius.circular(7)),
            ),
          ),
          const Spacer(),
          Container(
            height: 5,
            width: 9,
            margin: const EdgeInsets.only(bottom: 3),
            decoration: BoxDecoration(
              color: _ink,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tierBlock() {
    return SizedBox(
      width: 98,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(_crest, size: 13, color: _metal[0]),
          const SizedBox(height: 1),
          SizedBox(
            height: 34,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _LaurelPainter(color: _metal[1]),
                  ),
                ),
                ShaderMask(
                  shaderCallback: (bounds) => LinearGradient(
                    colors: _metal,
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ).createShader(bounds),
                  child: const Text(
                    'VIP',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      height: 1,
                      letterSpacing: 1,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1.5),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: _metal,
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              _tierWord,
              style: const TextStyle(
                color: _ink,
                fontSize: 9,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.2,
                height: 1.1,
              ),
            ),
          ),
          const SizedBox(height: 3),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < _stars; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 1),
                  child: Icon(Icons.star, size: 8, color: _metal[0]),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _memberPanel() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          fullName.isEmpty ? 'عميل BMP' : fullName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.right,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w800,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          cardNumber.isEmpty ? 'BMP00000001' : cardNumber,
          maxLines: 1,
          textDirection: TextDirection.ltr,
          style: TextStyle(
            color: _metal[0],
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 1,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 5),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(3),
          ),
          child: BarcodeWidget(
            barcode: Barcode.code128(),
            data: cardNumber.isEmpty ? 'BMP00000001' : cardNumber,
            width: 150,
            height: 26,
            drawText: false,
            color: _ink,
            backgroundColor: Colors.white,
          ),
        ),
      ],
    );
  }

  Widget _bottomStrip() {
    return Container(
      height: 26,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: _navy[0].withValues(alpha: .72),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Row(
        children: [
          Icon(Icons.chat, size: 10, color: _metal[0]),
          const SizedBox(width: 4),
          Text(
            _branchPhone,
            textDirection: TextDirection.ltr,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              height: 1,
              letterSpacing: .3,
            ),
          ),
          const SizedBox(width: 8),
          Container(width: 1, height: 12, color: Colors.white24),
          const SizedBox(width: 8),
          Icon(Icons.location_on, size: 10, color: _metal[0]),
          const SizedBox(width: 3),
          Expanded(
            child: Text(
              _branchAddress,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 9.5,
                fontWeight: FontWeight.w600,
                height: 1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SheenPainter extends CustomPainter {
  const _SheenPainter(this.colors);

  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final body = Path()
      ..moveTo(0, size.height * 0.80)
      ..quadraticBezierTo(
        size.width * 0.45,
        size.height * 0.70,
        size.width,
        size.height * 0.84,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      body,
      Paint()
        ..shader = LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(Offset.zero & size),
    );

    final edge = Path()
      ..moveTo(0, size.height * 0.80)
      ..quadraticBezierTo(
        size.width * 0.45,
        size.height * 0.70,
        size.width,
        size.height * 0.84,
      );
    canvas.drawPath(
      edge,
      Paint()
        ..color = Colors.white.withValues(alpha: .55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );
  }

  @override
  bool shouldRepaint(covariant _SheenPainter oldDelegate) =>
      oldDelegate.colors != colors;
}

class _LaurelPainter extends CustomPainter {
  const _LaurelPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final leaf = Paint()..color = color.withValues(alpha: .9);
    final arc = Paint()
      ..color = color.withValues(alpha: .7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    final center = Offset(size.width / 2, size.height / 2);
    for (final side in [-1, 1]) {
      final rect = Rect.fromCenter(
        center: center,
        width: size.width * 0.9,
        height: size.height * 1.15,
      );
      canvas.drawArc(
        rect,
        side < 0 ? 1.75 : 1.05,
        0.95,
        false,
        arc,
      );
      for (var i = 0; i < 4; i++) {
        final point = Offset(
          center.dx + side * size.width * (0.36 + i * 0.015),
          center.dy + (i - 1.5) * size.height * 0.17,
        );
        canvas.save();
        canvas.translate(point.dx, point.dy);
        canvas.rotate(side * (0.7 - i * 0.18));
        canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: 7, height: 3.2),
          leaf,
        );
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(covariant _LaurelPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// The back of the card: a QR that takes a phone to the app, plus the
/// invitation to install it. Drawn at the same design size as the front.
class BmpClubCardBack extends StatelessWidget {
  const BmpClubCardBack({
    super.key,
    required this.cardNumber,
    this.downloadUrl,
  });

  final String cardNumber;
  final String? downloadUrl;

  static const double designWidth = 320;
  static const double designHeight = 200;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: designWidth / designHeight,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFC6A15B), width: 1.5),
        ),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'حمّل تطبيق BMP',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF10213D),
                      ),
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'امسح الكود بكاميرا الموبايل: لو التطبيق متسطب هيفتح كارتك، '
                      'ولو مش متسطب هينزّله.',
                      style: TextStyle(
                        fontSize: 10.5,
                        height: 1.5,
                        color: Colors.black54,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      cardNumber.isEmpty ? 'BMP00000001' : cardNumber,
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1,
                        color: Color(0xFF10213D),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              BarcodeWidget(
                barcode: Barcode.qrCode(),
                data: downloadUrl ?? bmpCardLink(cardNumber),
                width: 112,
                height: 112,
                drawText: false,
                color: const Color(0xFF081526),
                backgroundColor: Colors.white,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
