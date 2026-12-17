import '../models/product.dart';
import 'api_client.dart';

class OrderService {
  OrderService(this.api);
  final ApiClient api;

  Future<dynamic> createOrder({
    required String customerToken,
    required String branchCode,
    required String fulfillmentType,
    required String paymentMethod,
    String? deliveryAddressId,
    String? prescriptionId,
    String? customerNotes,
    required Map<Product, int> items,
  }) {
    if (customerToken.isEmpty) {
      throw ApiException('سجّل الدخول أولًا قبل تأكيد الطلب.');
    }
    final uuid = RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[1-8][0-9a-fA-F]{3}-[89abAB][0-9a-fA-F]{3}-[0-9a-fA-F]{12}$');
    if (items.keys.any((product) => !uuid.hasMatch(product.id))) {
      throw ApiException('السلة تحتوي على منتجات تجريبية أو معرفات غير صالحة. لا يمكن إرسالها كطلب حقيقي.');
    }
    final body = <String, dynamic>{
      'branchCode': branchCode,
      'fulfillmentType': fulfillmentType,
      'paymentMethod': paymentMethod,
      if (deliveryAddressId != null) 'deliveryAddressId': deliveryAddressId,
      if (prescriptionId != null) 'prescriptionId': prescriptionId,
      if (customerNotes != null && customerNotes.isNotEmpty) 'customerNotes': customerNotes,
      'items': items.entries.map((e) => {
        'productId': e.key.id,
        'quantity': e.value,
      }).toList(),
    };
    return api.post('/orders', body, token: customerToken);
  }
}
