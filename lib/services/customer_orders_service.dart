
import 'package:supabase_flutter/supabase_flutter.dart';

class CustomerOrdersService {
  final SupabaseClient _client = Supabase.instance.client;

  Future<List<Map<String, dynamic>>> list() async {
    if (_client.auth.currentSession == null) {
      throw Exception('سجّل الدخول أولًا لعرض طلباتك.');
    }

    final result = await _client.rpc('get_my_bmp_orders');

    if (result is List) {
      return result
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }

    if (result is Map && result['orders'] is List) {
      return (result['orders'] as List)
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }

    throw Exception('صيغة سجل الطلبات غير متوقعة من خادم BMP.');
  }
}
