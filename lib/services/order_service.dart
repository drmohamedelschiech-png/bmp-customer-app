
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/product.dart';

class OrderService {
  final SupabaseClient _client = Supabase.instance.client;

  Future<Map<String, dynamic>> createOrder({
    required String branchId,
    required String fulfillmentType,
    required String paymentMethod,
    String? deliveryAddress,
    String? customerNotes,
    required Map<Product, int> items,
  }) async {
    if (_client.auth.currentSession == null) {
      throw Exception('سجّل الدخول أولًا قبل تأكيد الطلب.');
    }

    if (items.isEmpty) {
      throw Exception('السلة فارغة.');
    }

    if (items.entries.any((e) => e.value <= 0)) {
      throw Exception('تأكد من كميات المنتجات.');
    }

    final previewItem = items.keys.where(
      (product) => demoProducts.any((demo) => demo.id == product.id),
    );
    if (previewItem.isNotEmpty) {
      throw Exception(
        'في السلة منتج معاينة غير متاح للطلب: ${previewItem.first.name}. '
        'احذفه من السلة واطلب من المنتجات المتاحة في المتجر.',
      );
    }

    final result = await _client.rpc(
      'create_bmp_order',
      params: {
        'p_branch_id': branchId,
        'p_items': items.entries.map((e) => {
          'product_id': e.key.id,
          'quantity': e.value,
        }).toList(),
        'p_fulfillment': fulfillmentType,
        'p_payment_method': paymentMethod,
        'p_delivery_address': deliveryAddress,
        'p_notes': customerNotes,
      },
    );

    if (result is! Map) {
      throw Exception('استجابة غير متوقعة من خادم BMP.');
    }

    return Map<String, dynamic>.from(result);
  }
}
