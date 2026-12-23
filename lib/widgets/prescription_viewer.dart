import 'package:flutter/material.dart';

import '../services/prescription_service.dart';

/// Full-screen viewer for one prescription image.
///
/// A pharmacist has to read handwriting, so the thumbnail in a list is only
/// a way in: this shows the image edge to edge on black, with pinch zoom and
/// pan, and says plainly when the image itself cannot be loaded.
class PrescriptionViewer extends StatefulWidget {
  const PrescriptionViewer({super.key, required this.path, this.caption = ''});

  final String path;
  final String caption;

  static Future<void> open(
    BuildContext context, {
    required String path,
    String caption = '',
  }) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => PrescriptionViewer(path: path, caption: caption),
      ),
    );
  }

  @override
  State<PrescriptionViewer> createState() => _PrescriptionViewerState();
}

class _PrescriptionViewerState extends State<PrescriptionViewer> {
  String? _url;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final url = await PrescriptionService().imageUrl(widget.path);
      if (!mounted) return;
      setState(() {
        _url = url;
        _loading = false;
        if (url == null) {
          _error = widget.path.isEmpty
              ? 'مفيش صورة محفوظة للروشتة دي.'
              : 'التخزين رفض إنشاء رابط للصورة.';
        }
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _url = null;
        _loading = false;
        _error = '$error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(child: _body()),
            Positioned(
              top: 4,
              right: 4,
              child: IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close, color: Colors.white),
                tooltip: 'إغلاق',
              ),
            ),
            if (widget.caption.isNotEmpty)
              Positioned(
                left: 20,
                right: 20,
                bottom: 14,
                child: Text(
                  widget.caption,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _body() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white),
      );
    }
    final url = _url;
    if (url == null) {
      return _errorView();
    }
    return InteractiveViewer(
      minScale: 1,
      maxScale: 6,
      child: Center(
        child: Image.network(
          url,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) => _errorView(
            message: 'تعذر تحميل الصورة من التخزين.',
          ),
        ),
      ),
    );
  }

  Widget _errorView({String? message}) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.broken_image_outlined,
              color: Colors.white54,
              size: 56,
            ),
            const SizedBox(height: 14),
            Text(
              message ?? _error ?? 'تعذر تحميل الصورة.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 14),
            ),
            const SizedBox(height: 10),
            SelectableText(
              widget.path.isEmpty ? '(بدون مسار)' : widget.path,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white38, fontSize: 11),
            ),
            const SizedBox(height: 14),
            OutlinedButton(
              onPressed: _load,
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.white30),
              ),
              child: const Text('حاول تاني'),
            ),
          ],
        ),
      ),
    );
  }
}
