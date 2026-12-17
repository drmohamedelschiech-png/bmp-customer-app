import 'package:flutter/material.dart';
import '../config/api_config.dart';
import '../models/branch.dart';
import '../models/product.dart';
import '../services/api_client.dart';
import '../services/branch_service.dart';
import '../state/address_state.dart';
import '../state/app_state.dart';
import '../state/cart_state.dart';
import '../state/customer_session_state.dart';
import '../services/order_service.dart';
import 'addresses_screen.dart';

class CheckoutReviewScreen extends StatefulWidget {
  const CheckoutReviewScreen({
    super.key, required this.cart, required this.app, required this.addresses, required this.session,
  });
  final CartState cart;
  final AppState app;
  final AddressState addresses;
  final CustomerSessionState session;

  @override
  State<CheckoutReviewScreen> createState() => _CheckoutReviewScreenState();
}

class _CheckoutReviewScreenState extends State<CheckoutReviewScreen> {
  late final ApiClient api;
  late final Future<List<Branch>> branchesFuture;
  bool submitting = false;

  @override
  void initState() {
    super.initState();
    api = ApiClient();
    branchesFuture = ApiConfig.isConfigured
        ? BranchService(api).getActiveBranches()
        : Future.error(ApiException('لم يتم إعداد عنوان خادم BMP بعد.'));
  }

  @override
  void dispose() {
    api.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final products = widget.cart.selectedProducts;
    final address = widget.addresses.selected;
    final delivery = widget.app.fulfillment == 'توصيل للمنزل';
    final total = widget.cart.subtotal;

    return Scaffold(
      appBar: AppBar(title: const Text('مراجعة الطلب')),
      body: ListView(padding: const EdgeInsets.all(18), children: [
        _sectionTitle('المنتجات'),
        Card(child: Column(children: [
          for (final p in products)
            ListTile(
              title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text('${widget.cart.items[p.id]} × ${p.price.toStringAsFixed(2)} ج.م'),
              trailing: Text('${(p.price * (widget.cart.items[p.id] ?? 0)).toStringAsFixed(2)} ج.م'),
            ),
        ])),
        const SizedBox(height: 14),
        _sectionTitle('الفرع'),
        FutureBuilder<List<Branch>>(
          future: branchesFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Card(child: ListTile(leading: CircularProgressIndicator(), title: Text('جارٍ تحميل الفروع من خادم BMP...')));
            }
            if (snapshot.hasError) {
              return Card(child: ListTile(
                leading: const Icon(Icons.info_outline, color: Color(0xFFC6A15B)),
                title: Text(widget.app.selectedBranch),
                subtitle: const Text('اسم الفرع ظاهر كتفضيل واجهة. لم يتم التحقق من كوده أو بياناته من الخادم.'),
              ));
            }
            final branches = snapshot.data ?? [];
            final chosen = branches.where((b) => b.name.contains(widget.app.selectedBranch)).firstOrNull;
            return Card(child: ListTile(
              leading: const Icon(Icons.storefront_outlined, color: Color(0xFFC6A15B)),
              title: Text(chosen?.name ?? widget.app.selectedBranch),
              subtitle: Text(chosen == null ? 'لم نتمكن من مطابقة الفرع المختار ببيانات الخادم.' : '${chosen.address}\nكود الفرع: ${chosen.code}'),
              isThreeLine: true,
            ));
          },
        ),
        const SizedBox(height: 14),
        _sectionTitle(delivery ? 'عنوان التوصيل' : 'الاستلام من الفرع'),
        Card(child: ListTile(
          leading: Icon(delivery ? Icons.location_on_outlined : Icons.store_mall_directory_outlined, color: const Color(0xFFC6A15B)),
          title: Text(delivery ? (address == null ? 'لم يتم اختيار عنوان' : '${address.label} — ${address.recipient}') : 'استلام من ${widget.app.selectedBranch}'),
          subtitle: Text(delivery ? (address?.fullAddress ?? 'أضف عنوانًا قبل متابعة الطلب') : 'سيتم تأكيد تفاصيل الاستلام بعد تفعيل الطلبات على الخادم.'),
          trailing: delivery ? const Icon(Icons.chevron_left) : null,
          onTap: delivery ? () => Navigator.push(context, MaterialPageRoute(builder: (_) => AddressesScreen(state: widget.addresses))) : null,
        )),
        const SizedBox(height: 14),
        _sectionTitle('طريقة الدفع'),
        Card(child: ListTile(
          leading: const Icon(Icons.payment_outlined, color: Color(0xFFC6A15B)),
          title: Text(widget.app.payment),
          subtitle: Text(widget.app.payment == 'دفع إلكتروني' ? 'بوابة الدفع الإلكتروني غير مفعلة بعد.' : 'الدفع نقدًا عند الاستلام — غير مُنشأ حتى الآن.'),
        )),
        const SizedBox(height: 14),
        _sectionTitle('ملخص الحساب'),
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(children: [
          _priceLine('قيمة المنتجات', total),
          const Divider(height: 22),
          _priceLine('الإجمالي المبدئي', total, bold: true),
          const SizedBox(height: 8),
          const Text('لا تشمل هذه القيمة رسوم توصيل أو خصومات؛ يتم حسابها بعد ربط قواعد التسعير الفعلية.', style: TextStyle(fontSize: 11, color: Colors.black54, height: 1.5)),
        ]))),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: submitting ? null : () => _attemptSubmit(delivery, address, products),
          child: submitting
            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
            : const Text('تأكيد الطلب'),
        ),
        const SizedBox(height: 8),
        const Text('هذه نسخة مراجعة وتجهيز. لن يتم إرسال طلب أو تحصيل أموال قبل تفعيل تسجيل العميل والتحقق من العنوان والمخزون والخادم.', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: Colors.black54, height: 1.5)),
      ]),
    );
  }

  Future<void> _attemptSubmit(bool delivery, dynamic address, List<Product> products) async {
    if (widget.cart.items.isEmpty) {
      _message('السلة فارغة.');
      return;
    }
    if (delivery && address == null) {
      _message('أضف عنوان التوصيل واختره أولًا.');
      return;
    }
    if (products.any((p) => p.requiresPrescription)) {
      _message('توجد منتجات تتطلب وصفة طبية. يجب مراجعة الروشتة واعتمادها بواسطة صيدلي قبل تأكيد الطلب.');
      return;
    }
    if (!widget.session.isAuthenticated || widget.session.token == null) {
      _message('سجّل الدخول برقم هاتفك أولًا قبل إنشاء الطلب.');
      return;
    }
    if (delivery) {
      _message('عنوان التوصيل الحالي محفوظ محليًا فقط. يلزم حفظه على خادم BMP والحصول على address ID قبل إرسال الطلب.');
      return;
    }
    if (!ApiConfig.isConfigured) {
      _message('الخادم غير متصل. لم يتم إرسال الطلب.');
      return;
    }
    setState(() => submitting = true);
    try {
      final branches = await branchesFuture;
      final branch = branches.where((b) => b.name.contains(widget.app.selectedBranch)).firstOrNull;
      if (branch == null || branch.code.isEmpty) {
        _message('تعذر مطابقة الفرع المختار مع فرع نشط على الخادم. لم يتم إرسال الطلب.');
        return;
      }
      final result = await OrderService(api).createOrder(
        customerToken: widget.session.token!,
        branchCode: branch.code,
        fulfillmentType: delivery ? 'delivery' : 'pickup',
        paymentMethod: widget.app.payment == 'دفع إلكتروني' ? 'online' : 'cash',
        items: {for (final product in products) product: widget.cart.items[product.id] ?? 0},
      );
      if (!mounted) return;
      _message('تم استلام الطلب من الخادم: ${result is Map ? (result['orderNumber'] ?? result['id'] ?? '') : ''}');
      widget.cart.clear();
    } on ApiException catch (e) {
      _message(e.statusCode == 503
        ? 'خدمة الطلبات غير مفعّلة على الخادم بعد. لم يتم إنشاء الطلب.'
        : 'تعذر إنشاء الطلب: ${e.message}');
    } catch (_) {
      _message('تعذر الاتصال بالخادم. لم يتم تأكيد الطلب.');
    } finally {
      if (mounted) setState(() => submitting = false);
    }
  }

  void _message(String value) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  Widget _sectionTitle(String value) => Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: Text(value, style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF10213D), fontSize: 16)),
  );

  Widget _priceLine(String label, double amount, {bool bold = false}) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(label, style: TextStyle(fontWeight: bold ? FontWeight.w900 : FontWeight.normal)),
      Text('${amount.toStringAsFixed(2)} ج.م', style: TextStyle(fontWeight: bold ? FontWeight.w900 : FontWeight.w600, color: const Color(0xFF10213D))),
    ],
  );
}
