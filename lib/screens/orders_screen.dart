
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  final SupabaseClient supabase = Supabase.instance.client;

  late Future<List<Map<String, dynamic>>> future;

  @override
  void initState() {
    super.initState();
    future = _loadOrders();
  }

  Future<List<Map<String, dynamic>>> _loadOrders() async {
    if (supabase.auth.currentSession == null) {
      throw Exception('سجّل الدخول لعرض طلباتك.');
    }

    final result = await supabase.rpc('get_my_bmp_orders');

    if (result == null) return [];

    if (result is List) {
      return result
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();
    }

    if (result is Map) {
      final data = result['orders'];
      if (data is List) {
        return data
            .map((item) => Map<String, dynamic>.from(item as Map))
            .toList();
      }
    }

    throw Exception('صيغة بيانات الطلبات غير متوقعة.');
  }

  void _refresh() {
    setState(() {
      future = _loadOrders();
    });
  }

  String _value(Map<String, dynamic> data, String key) {
    return (data[key] ?? '').toString();
  }

  String _statusLabel(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return 'قيد المراجعة';
      case 'confirmed':
        return 'تم تأكيد الطلب';
      case 'processing':
        return 'جارٍ تجهيز الطلب';
      case 'ready':
        return 'جاهز للاستلام';
      case 'out_for_delivery':
        return 'خرج للتوصيل';
      case 'completed':
        return 'مكتمل';
      case 'cancelled':
        return 'ملغي';
      default:
        return status.isEmpty ? 'غير محددة' : status;
    }
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return Colors.green;
      case 'cancelled':
        return Colors.red;
      case 'confirmed':
      case 'processing':
      case 'ready':
      case 'out_for_delivery':
        return const Color(0xFF246B9E);
      default:
        return const Color(0xFFC18A2D);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('طلباتي'),
        actions: [
          IconButton(
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
            tooltip: 'تحديث الطلبات',
          ),
        ],
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.receipt_long_outlined,
                      size: 48,
                      color: Color(0xFFC6A15B),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'تعذر تحميل الطلبات',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 17,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.black54,
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: _refresh,
                      child: const Text('إعادة المحاولة'),
                    ),
                  ],
                ),
              ),
            );
          }

          final rows = snapshot.data ?? [];

          if (rows.isEmpty) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.shopping_bag_outlined,
                    size: 55,
                    color: Color(0xFFC6A15B),
                  ),
                  SizedBox(height: 12),
                  Text(
                    'لا توجد طلبات مسجلة حتى الآن.',
                    style: TextStyle(fontSize: 16),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async {
              _refresh();
              await future;
            },
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: rows.length,
              itemBuilder: (context, index) {
                final order = rows[index];

                final orderNumber =
                    order['order_number'] ??
                    order['orderNumber'] ??
                    order['id'] ??
                    '';

                final status =
                    _value(order, 'status');

                final total =
                    order['total'] ??
                    order['total_amount'] ??
                    order['totalAmount'] ??
                    '—';

                final fulfillment =
                    _value(order, 'fulfillment');

                final items = order['items'] ??
                    order['order_items'];

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.receipt_long,
                              color: Color(0xFFC6A15B),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'طلب رقم $orderNumber',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            const Text('حالة الطلب: '),
                            Text(
                              _statusLabel(status),
                              style: TextStyle(
                                color: _statusColor(status),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text('الإجمالي: $total ج.م'),
                        if (fulfillment.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            fulfillment == 'delivery'
                                ? 'طريقة الاستلام: توصيل للمنزل'
                                : 'طريقة الاستلام: استلام من الفرع',
                          ),
                        ],
                        if (items is List && items.isNotEmpty) ...[
                          const Divider(height: 22),
                          const Text(
                            'المنتجات:',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          for (final item in items)
                            if (item is Map)
                              Padding(
                                padding: const EdgeInsets.only(
                                  bottom: 5,
                                ),
                                child: Text(
                                  '${item['product_name'] ?? item['name'] ?? 'منتج'}'
                                  ' × ${item['quantity'] ?? 1}',
                                ),
                              ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
