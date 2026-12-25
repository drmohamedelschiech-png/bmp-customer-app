import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/product.dart';
import '../state/cart_state.dart';
import 'app_shell.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key, this.cart});

  final CartState? cart;

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  final SupabaseClient supabase = Supabase.instance.client;

  late Future<List<Map<String, dynamic>>> future;
  bool reordering = false;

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
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    }

    if (result is Map) {
      final data = result['orders'];

      if (data is List) {
        return data
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
      }
    }

    throw Exception('صيغة بيانات الطلبات غير متوقعة.');
  }

  Future<void> _refresh() async {
    final nextFuture = _loadOrders();

    setState(() {
      future = nextFuture;
    });

    await nextFuture;
  }

  String _value(Map<String, dynamic> data, String key) {
    return (data[key] ?? '').toString();
  }

  double _number(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _money(dynamic value) {
    return '${_number(value).toStringAsFixed(2)} ج.م';
  }

  String _date(dynamic value) {
    if (value == null) return 'غير محدد';

    final parsed = DateTime.tryParse(value.toString());
    if (parsed == null) return 'غير محدد';

    final local = parsed.toLocal();

    return '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/'
        '${local.year} - '
        '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
  }

  String _statusLabel(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return 'قيد المراجعة';
      case 'confirmed':
      case 'processing':
        return 'تم التأكيد';
      case 'preparing':
        return 'جارٍ تجهيز الطلب';
      case 'ready':
        return 'جاهز للاستلام';
      case 'out_for_delivery':
        return 'خرج للتوصيل';
      case 'completed':
      case 'delivered':
        return 'تم التسليم';
      case 'cancelled':
        return 'ملغي';
      default:
        return status.isEmpty ? 'غير محددة' : status;
    }
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
      case 'delivered':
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

  Future<void> _reorder(List<dynamic> items) async {
    final cart = widget.cart;
    if (cart == null) return;

    final ids = <String>[];
    final wanted = <String, int>{};
    for (final item in items) {
      if (item is! Map) continue;
      final id = '${item['product_id'] ?? ''}';
      if (id.isEmpty) continue;
      final qty = item['quantity'] is num
          ? (item['quantity'] as num).toInt()
          : int.tryParse('${item['quantity']}') ?? 1;
      ids.add(id);
      wanted[id] = (wanted[id] ?? 0) + qty;
    }

    if (ids.isEmpty) {
      _say('مفيش منتجات في الطلب ده.');
      return;
    }

    setState(() => reordering = true);

    try {
      final rows = await supabase
          .from('store_products')
          .select('id,name,category,description,selling_price')
          .inFilter('id', ids);

      final found = <String>{};
      for (final row in (rows as List)) {
        if (row is! Map) continue;
        final product = Product.fromJson(Map<String, dynamic>.from(row));
        found.add(product.id);
        final count = wanted[product.id] ?? 1;
        for (var i = 0; i < count; i++) {
          cart.add(product);
        }
      }

      final skipped = ids.where((id) => !found.contains(id)).length;

      if (!mounted) return;
      final navigator = Navigator.of(context);
      final messenger = ScaffoldMessenger.of(context);
      navigator.popUntil((route) => route.isFirst);
      AppShell.openCartTab();

      messenger.showSnackBar(
        SnackBar(
          content: Text(
            skipped == 0
                ? 'تمت إضافة منتجات الطلب للسلة.'
                : 'تمت إضافة المتاح، و$skipped منتج مش متاح دلوقتي.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      _say('تعذر إعادة الطلب: $error');
    } finally {
      if (mounted) setState(() => reordering = false);
    }
  }

  void _say(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  String _fulfillmentLabel(String value) {
    switch (value) {
      case 'delivery':
        return 'توصيل للمنزل';
      case 'pickup':
        return 'استلام من الفرع';
      default:
        return value.isEmpty ? 'غير محدد' : value;
    }
  }

  String _paymentLabel(String value) {
    switch (value) {
      case 'cash':
        return 'نقدي عند الاستلام';
      case 'electronic':
        return 'دفع إلكتروني';
      default:
        return value.isEmpty ? 'غير محدد' : value;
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
            onRefresh: _refresh,
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: rows.length,
              itemBuilder: (context, index) {
                final order = rows[index];

                final orderNumber =
                    order['order_number'] ?? order['id'] ?? '';

                final status = _value(order, 'status');
                final fulfillment = _value(order, 'fulfillment');
                final payment = _value(order, 'payment_method');
                final items = order['items'];

                return Card(
                  margin: const EdgeInsets.only(bottom: 14),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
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

                        const SizedBox(height: 10),

                        Row(
                          children: [
                            const Text('حالة الطلب: '),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: _statusColor(status).withOpacity(.12),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                _statusLabel(status),
                                style: TextStyle(
                                  color: _statusColor(status),
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 8),

                        _infoLine(
                          'تاريخ الطلب',
                          _date(order['created_at']),
                        ),

                        _infoLine(
                          'طريقة الاستلام',
                          _fulfillmentLabel(fulfillment),
                        ),

                        _infoLine(
                          'طريقة الدفع',
                          _paymentLabel(payment),
                        ),

                        if (fulfillment == 'delivery' &&
                            _value(order, 'delivery_address').isNotEmpty)
                          _infoLine(
                            'عنوان التوصيل',
                            _value(order, 'delivery_address'),
                          ),

                        const Divider(height: 24),

                        if (items is List && items.isNotEmpty) ...[
                          const Text(
                            'المنتجات',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 15,
                            ),
                          ),

                          const SizedBox(height: 8),

                          for (final item in items)
                            if (item is Map)
                              Padding(
                                padding: const EdgeInsets.only(
                                  bottom: 9,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '${item['product_name'] ?? 'منتج'} × ${item['quantity'] ?? 1}',
                                      ),
                                    ),
                                    Text(
                                      _money(item['line_total']),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                          const Divider(height: 20),
                        ],

                        if (widget.cart != null &&
                            items is List &&
                            items.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: OutlinedButton.icon(
                              onPressed: reordering
                                  ? null
                                  : () => _reorder(items),
                              icon: const Icon(Icons.refresh),
                              label: const Text('إعادة الطلب'),
                            ),
                          ),

                        _infoLine(
                          'قيمة المنتجات',
                          _money(order['subtotal']),
                        ),

                        _infoLine(
                          'الخصم',
                          _money(order['discount']),
                        ),

                        _infoLine(
                          'رسوم التوصيل',
                          _money(order['delivery_fee']),
                        ),

                        const Divider(height: 20),

                        Row(
                          mainAxisAlignment:
                              MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'الإجمالي النهائي',
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 16,
                              ),
                            ),
                            Text(
                              _money(order['total']),
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 17,
                                color: Color(0xFF10213D),
                              ),
                            ),
                          ],
                        ),

                        if (_value(order, 'notes').isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Text(
                            'ملاحظات: ${_value(order, 'notes')}',
                            style: const TextStyle(
                              color: Colors.black54,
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

  Widget _infoLine(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.black54,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
