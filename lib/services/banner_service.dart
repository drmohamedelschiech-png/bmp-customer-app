import 'package:supabase_flutter/supabase_flutter.dart';

class BannerSlide {
  const BannerSlide({required this.name, required this.url});

  final String name;
  final String url;
}

class BannerService {
  BannerService({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  static const String bucket = 'banners';
  static const Duration _cacheFor = Duration(minutes: 10);

  static List<BannerSlide>? _cached;
  static DateTime? _cachedAt;

  final SupabaseClient _client;

  Future<List<BannerSlide>> load() async {
    final cached = _cached;
    final at = _cachedAt;
    if (cached != null &&
        at != null &&
        DateTime.now().difference(at) < _cacheFor) {
      return cached;
    }

    try {
      final files = await _client.storage.from(bucket).list();
      final names = files.map((file) => file.name).where(_isImage).toList()
        ..sort();

      final slides = names
          .map(
            (name) => BannerSlide(
              name: name,
              url: _client.storage.from(bucket).getPublicUrl(name),
            ),
          )
          .toList();

      _cached = slides;
      _cachedAt = DateTime.now();
      return slides;
    } catch (_) {
      return const <BannerSlide>[];
    }
  }

  static bool _isImage(String name) {
    final lower = name.toLowerCase();
    if (lower.startsWith('.')) return false;
    return lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.png') ||
        lower.endsWith('.webp');
  }
}
