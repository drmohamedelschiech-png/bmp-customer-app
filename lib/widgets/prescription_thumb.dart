import 'package:flutter/material.dart';

import '../services/prescription_service.dart';

/// Thumbnail of a stored prescription image, resolved through a signed URL.
///
/// The URL is requested once per widget, so a rebuild never re-signs it, and
/// a missing or refused image shows a placeholder instead of an empty tile.
class PrescriptionThumb extends StatefulWidget {
  const PrescriptionThumb({
    super.key,
    required this.path,
    this.size = 64,
    this.onTap,
  });

  final String path;
  final double size;
  final VoidCallback? onTap;

  @override
  State<PrescriptionThumb> createState() => _PrescriptionThumbState();
}

class _PrescriptionThumbState extends State<PrescriptionThumb> {
  late final Future<String?> _url =
      PrescriptionService().imageUrl(widget.path);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: FutureBuilder<String?>(
          future: _url,
          builder: (context, snapshot) {
            final url = snapshot.data;
            if (url == null) {
              return const _ThumbPlaceholder(
                icon: Icons.description_outlined,
                color: Color(0xFFC6A15B),
              );
            }
            return Image.network(
              url,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) =>
                  const _ThumbPlaceholder(
                icon: Icons.broken_image_outlined,
                color: Color(0xFF9E3B3B),
              ),
            );
          },
          ),
        ),
      ),
    );
  }
}

class _ThumbPlaceholder extends StatelessWidget {
  const _ThumbPlaceholder({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        color: const Color(0xFFF5EFE2),
        child: Icon(icon, color: color),
      );
}
