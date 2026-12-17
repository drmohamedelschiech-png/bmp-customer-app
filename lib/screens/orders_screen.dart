import 'package:flutter/material.dart';
import '../config/api_config.dart';
import '../services/api_client.dart';
import '../services/customer_orders_service.dart';
import '../state/customer_session_state.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key, required this.session});
  final CustomerSessionState session;
  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  late final ApiClient api;
  late Future<List<Map<String, dynamic>>> future;

  @override
  void initState() {
    super.initState();
    api = ApiClient();
    future = _load();
  }

  Future<List<Map<String, dynamic>>> _load() {
    if (!ApiConfig.isConfigured) return Future.error(ApiException('خادم BMP غير مضبوط.'));
    final token = widget.session.token;
    if (token == null || token.isEmpty) return Future.error(ApiException('سجّل الدخول لعرض طلباتك.'));
    return CustomerOrdersService(api).list(token);
  }

  @override
  void dispose() { api.close(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('طلباتي'), actions: [
      IconButton(onPressed: () => setState(() => future = _load()), icon: const Icon(Icons.refresh)),
    ]),
    body: FutureBuilder<List<Map<String, dynamic>>>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (snapshot.hasError) {
          return Center(child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.receipt_long_outlined, size: 48, color: Color(0xFFC6A15B)),
              const SizedBox(height: 12),
              const Text('تعذر تحميل الطلبات', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
              const SizedBox(height: 8),
              Text('${snapshot.error}', textAlign: TextAlign.center, style: const TextStyle(color: Colors.black54)),
              const SizedBox(height: 12),
              OutlinedButton(onPressed: () => setState(() => future = _load()), child: const Text('إعادة المحاولة')),
            ]),
          ));
        }
        final rows = snapshot.data ?? [];
        if (rows.isEmpty) return const Center(child: Text('لا توجد طلبات مسجلة حتى الآن.'));
        return ListView.builder(
          padding: const EdgeInsets.all(16), itemCount: rows.length,
          itemBuilder: (_, i) {
            final order = rows[i];
            return Card(child: ListTile(
              leading: const Icon(Icons.receipt_long, color: Color(0xFFC6A15B)),
              title: Text('طلب رقم ${order['orderNumber'] ?? order['id'] ?? ''}'),
              subtitle: Text('الحالة: ${order['status'] ?? 'غير محددة'}\nالإجمالي: ${order['total'] ?? '—'} ج.م'),
              isThreeLine: true,
            ));
          },
        );
      },
    ),
  );
}
