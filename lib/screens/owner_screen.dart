import 'package:flutter/material.dart';

import '../models/owner_order.dart';
import '../services/owner_service.dart';
import '../state/app_state.dart';
import '../widgets/owner_club_panel.dart';
import '../widgets/owner_prescriptions_panel.dart';
import '../widgets/owner_stamps_panel.dart';

const ownerStatuses = <String>[
  'قيد المراجعة',
  'تم التأكيد',
  'جاهز',
  'تم التسليم',
  'ملغي',
];

/// The owner picker shows Arabic labels; public.orders.status stores these
/// codes, which is the vocabulary orders_status_check allows.
const orderStatusCodes = <String, String>{
  'قيد المراجعة': 'pending',
  'تم التأكيد': 'confirmed',
  'جاهز': 'ready',
  'تم التسليم': 'completed',
  'ملغي': 'cancelled',
};

const orderStatusLabels = <String, String>{
  'pending': 'قيد المراجعة',
  'confirmed': 'تم التأكيد',
  'preparing': 'قيد التحضير',
  'ready': 'جاهز',
  'out_for_delivery': 'في الطريق',
  'completed': 'تم التسليم',
  'delivered': 'تم التسليم',
  'cancelled': 'ملغي',
};

class OwnerScreen extends StatefulWidget {
  const OwnerScreen({super.key, required this.app, this.service});

  final AppState app;
  final OwnerService? service;

  @override
  State<OwnerScreen> createState() => _OwnerScreenState();
}

class _OwnerScreenState extends State<OwnerScreen> {
  late final OwnerService _service = widget.service ?? OwnerService();
  late Future<List<OwnerOrder>> _orders = _load();
  String? _error;

  Future<List<OwnerOrder>> _load() async {
    try {
      final orders = await _service.recentOrders(
        branchId: widget.app.selectedBranchId,
      );
      _error = null;
      return orders;
    } catch (error) {
      _error = '$error';
      return const <OwnerOrder>[];
    }
  }

  void _reload() {
    setState(() {
      _orders = _load();
    });
  }

  Future<void> _changeStatus(OwnerOrder order, String status) async {
    try {
      await _service.setStatus(order.id, orderStatusCodes[status] ?? status);
      if (!mounted) return;
      _reload();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تم تحديث الطلب #${order.orderNumber}')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر تحديث الطلب: $error')),
      );
    }
  }

  void _openStatusSheet(OwnerOrder order) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'حالة الطلب #${order.orderNumber}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
              for (final status in ownerStatuses)
                ListTile(
                  leading: Icon(
                    (orderStatusCodes[status] ?? status) == order.status
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                  ),
                  title: Text(status),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _changeStatus(order, status);
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('الأونر'),
          actions: [
            IconButton(
              onPressed: _reload,
              icon: const Icon(Icons.refresh),
              tooltip: 'تحديث',
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'الطلبات'),
              Tab(text: 'نادي BMP'),
              Tab(text: 'الأختام'),
              Tab(text: 'الروشتات'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _ordersTab(),
            const OwnerClubPanel(),
            OwnerStampsPanel(app: widget.app),
            OwnerPrescriptionsPanel(app: widget.app),
          ],
        ),
      ),
    );
  }

  Widget _ordersTab() {
    return FutureBuilder<List<OwnerOrder>>(
        future: _orders,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final failure = _error;
          if (failure != null) {
            return OwnerMessage(
              text: 'تعذر تحميل الطلبات.\n$failure',
              onRetry: _reload,
            );
          }
          final orders = snapshot.data ?? const <OwnerOrder>[];
          if (orders.isEmpty) {
            return OwnerMessage(
              text: 'مفيش طلبات في فرع '
                  '${widget.app.selectedBranch} لحد دلوقتي.',
              onRetry: _reload,
            );
          }
          return RefreshIndicator(
            onRefresh: () async {
              _reload();
              await _orders;
            },
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: orders.length,
              itemBuilder: (context, i) {
                final order = orders[i];
                return OwnerOrderCard(
                  order: order,
                  onChangeStatus: () => _openStatusSheet(order),
                );
              },
            ),
          );
        },
    );
  }
}

class OwnerOrderCard extends StatelessWidget {
  const OwnerOrderCard({
    super.key,
    required this.order,
    required this.onChangeStatus,
  });

  final OwnerOrder order;
  final VoidCallback onChangeStatus;

  @override
  Widget build(BuildContext context) {
    final statusLabel = orderStatusLabels[order.status] ?? order.status;
    final customer = '${order.customerName} ${order.customerPhone}'.trim();
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        onTap: onChangeStatus,
        title: Text('#${order.orderNumber}'),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(customer.isEmpty ? 'عميل غير معروف' : customer),
            Text('${ownerFormatDate(order.createdAt)} • $statusLabel'),
          ],
        ),
        trailing: Text(
          '${order.total.toStringAsFixed(2)} ج.م',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}

class OwnerMessage extends StatelessWidget {
  const OwnerMessage({super.key, required this.text, required this.onRetry});

  final String text;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(text, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: onRetry,
              child: const Text('حاول تاني'),
            ),
          ],
        ),
      ),
    );
  }
}

String ownerFormatDate(String iso) {
  final parsed = DateTime.tryParse(iso);
  if (parsed == null) return iso;
  final local = parsed.toLocal();
  final day = '${local.year}-${_two(local.month)}-${_two(local.day)}';
  final time = '${_two(local.hour)}:${_two(local.minute)}';
  return '$day $time';
}

String _two(int value) => value < 10 ? '0$value' : '$value';
