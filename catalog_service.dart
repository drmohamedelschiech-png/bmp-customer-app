import '../models/product.dart';
import 'api_client.dart';

class CatalogService {
  CatalogService(this.api);
  final ApiClient api;

  Future<List<Product>> getProducts({String? query, int page = 1, int limit = 40}) async {
    final params = <String, String>{
      'page': '$page',
      'limit': '$limit',
      if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
    };
    final response = await api.get('/catalog/products', query: params);
    if (response is! Map || response['items'] is! List) {
      throw ApiException('استجابة المنتجات من الخادم غير متوقعة.');
    }
    return (response['items'] as List)
        .whereType<Map>()
        .map((item) => Product.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<List<Map<String, dynamic>>> getCategories() async {
    final response = await api.get('/catalog/categories');
    if (response is! List) throw ApiException('استجابة الأقسام غير متوقعة.');
    return response.whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item)).toList();
  }
}
