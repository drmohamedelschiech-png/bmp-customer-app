import 'api_client.dart';

class CustomerOrdersService {
  CustomerOrdersService(this.api);
  final ApiClient api;

  Future<List<Map<String, dynamic>>> list(String token) async {
    final result = await api.get('/customers/me/orders', token: token);
    final rows = result is List ? result : (result is Map ? result['items'] : null);
    if (rows is! List) throw ApiException('صيغة سجل الطلبات غير متوقعة.');
    return rows.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }
}
