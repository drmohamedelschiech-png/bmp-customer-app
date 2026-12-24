import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/product.dart';
import '../state/address_state.dart';
import '../state/app_state.dart';
import '../state/cart_state.dart';
import '../state/customer_session_state.dart';
import '../services/branch_whatsapp.dart';
import '../services/customer_identity_service.dart';
import '../services/order_service.dart';
import 'addresses_screen.dart';
import 'orders_screen.dart';
import 'otp_login_screen.dart';

class CheckoutReviewScreen extends StatefulWidget {
  const CheckoutReviewScreen({
    super.key,
    required this.cart,
    required this.app,
    required this.addresses,
    required this.session,
  });

  final CartState cart;
  final AppState app;
  final AddressState addresses;
  final CustomerSessionState session;

  @override
  State<CheckoutReviewScreen> createState() => _CheckoutReviewScreenState();
}

class _CheckoutReviewScreenState extends State<CheckoutReviewScreen> {
  final supabase = Supabase.instance.client;
  final notesController = TextEditingController();
  final customerNameController = TextEditingController();
  final customerPhoneController = TextEditingController();

  late final Future<List<Map<String, dynamic>>> branchesFuture;
  bool submitting = false;

  @override
  void initState() {
    super.initState();
    branchesFuture = _loadBranches();

    final values = CustomerIdentityService().metadataValues();
    customerNameController.text = values['full_name'] ?? '';
    customerPhoneController.text = values['phone'] ?? '';
  }

  @override
  void dispose() {
    notesController.dispose();
    customerNameController.dispose();
    customerPhoneController.dispose();
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> _loadBranches() async {
    final result = await supabase
        .from('branches')
        .select('id, name, code, address')
        .eq('active', true);

    return List<Map<String, dynamic>>.from(result);
  }

  String _normalizeBranch(String value) {
    return value.trim().toLowerCase();
  }

  Map<String, dynamic>? _findChosenBranch(
    List<Map<String, dynamic>> branches,
  ) {
    final selected = _normalizeBranch(widget.app.selectedBranch);

    for (final branch in branches) {
      final name = _normalizeBranch((branch['name'] ?? '').toString());
      final code = _normalizeBranch((branch['code'] ?? '').toString());

      if (selected == name || selected == code || name.contains(selected)) {
        return branch;
      }
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    final products = widget.cart.selectedProducts;
    final address = widget.addresses.selected;
    final delivery = widget.app.fulfillment == 'توصيل للمنزل';
    final total = widget.cart.subtotal;
    final isAuthenticated = supabase.auth.currentSession != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('مراجعة الطلب'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          _sectionTitle('المنتجات'),
          Card(
            child: Column(
              children: [
                for (final p in products)
                  ListTile(
                    title: Text(
                      p.name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${widget.cart.items[p.id]} × ${p.price.toStringAsFixed(2)} ج.م',
                    ),
                    trailing: Text(
                      '${(p.price * (widget.cart.items[p.id] ?? 0)).toStringAsFixed(2)} ج.م',
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _sectionTitle('الفرع'),
          FutureBuilder<List<Map<String, dynamic>>>(
            future: branchesFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Card(
                  child: ListTile(
                    leading: CircularProgressIndicator(),
                    title: Text('جارٍ تحميل الفروع...'),
                  ),
                );
              }

              if (snapshot.hasError) {
                return const Card(
                  child: ListTile(
                    title: Text('تعذر تحميل الفروع من الخادم.'),
                  ),
                );
              }

              final branches = snapshot.data ?? [];
              final chosen = _findChosenBranch(branches);

              return Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.storefront_outlined,
                    color: Color(0xFFC6A15B),
                  ),
                  title: Text(
                    chosen?['name']?.toString() ?? widget.app.selectedBranch,
                  ),
                  subtitle: Text(
                    chosen == null
                        ? 'لم يتم العثور على الفرع المختار.'
                        : '${chosen['address'] ?? ''}\nكود الفرع: ${chosen['code'] ?? ''}',
                  ),
                  isThreeLine: true,
                ),
              );
            },
          ),
          const SizedBox(height: 14),
          _sectionTitle(delivery ? 'عنوان التوصيل' : 'الاستلام من الفرع'),
          if (delivery)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final saved in widget.addresses.addresses)
                      ChoiceChip(
                        label: Text(saved.label),
                        selected: widget.addresses.selectedId == saved.id,
                        onSelected: (_) {
                          setState(() {
                            widget.addresses.select(saved.id);
                          });
                        },
                      ),
                    ActionChip(
                      avatar: const Icon(Icons.add, size: 18),
                      label: const Text('عنوان جديد'),
                      onPressed: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                AddressesScreen(state: widget.addresses),
                          ),
                        );
                        if (mounted) setState(() {});
                      },
                    ),
                  ],
                ),
                if (address != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    address.fullAddress,
                    style: const TextStyle(
                      color: Colors.black54,
                      height: 1.5,
                    ),
                  ),
                ] else ...[
                  const SizedBox(height: 8),
                  const Text(
                    'أضف عنوانًا قبل متابعة الطلب.',
                    style: TextStyle(color: Color(0xFF9E3B3B)),
                  ),
                ],
              ],
            )
          else
            Card(
              child: ListTile(
                leading: const Icon(
                  Icons.store_mall_directory_outlined,
                  color: Color(0xFFC6A15B),
                ),
                title: Text('استلام من ${widget.app.selectedBranch}'),
                subtitle: const Text('سيتم الاستلام من الفرع المختار.'),
              ),
            ),
          const SizedBox(height: 14),
          _sectionTitle('طريقة الدفع'),
          Card(
            child: ListTile(
              leading: const Icon(
                Icons.payment_outlined,
                color: Color(0xFFC6A15B),
              ),
              title: Text(widget.app.payment),
              subtitle: Text(
                widget.app.payment == 'دفع إلكتروني'
                    ? 'سيتم تسجيل طريقة الدفع الإلكتروني، لكن بوابة التحصيل غير مفعلة بعد.'
                    : 'الدفع نقدًا.',
              ),
            ),
          ),
          const SizedBox(height: 14),
          _sectionTitle('بيانات العميل'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  TextField(
                    controller: customerNameController,
                    enabled: !submitting,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'الاسم بالكامل',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: customerPhoneController,
                    enabled: !submitting,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'رقم الموبايل',
                      hintText: '01xxxxxxxxx',
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          _sectionTitle('ملاحظات الطلب (اختياري)'),
          TextField(
            controller: notesController,
            maxLines: 2,
            decoration: const InputDecoration(
              hintText: 'مثال: الاتصال قبل التوصيل، أو علامة مميزة للعنوان',
              prefixIcon: Icon(Icons.note_alt_outlined),
            ),
          ),
          const SizedBox(height: 14),
          _sectionTitle('ملخص الحساب'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _priceLine('قيمة المنتجات', total),
                  const Divider(height: 22),
                  _priceLine('الإجمالي المبدئي', total, bold: true),
                  const SizedBox(height: 8),
                  const Text(
                    'لا تشمل هذه القيمة رسوم التوصيل أو الخصومات التي قد يضيفها الصيدلي.',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.black54,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (!isAuthenticated)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: OutlinedButton.icon(
                onPressed: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => OtpLoginScreen(session: widget.session),
                    ),
                  );
                  if (mounted) setState(() {});
                },
                icon: const Icon(Icons.login),
                label: const Text('سجّل الدخول لإتمام الطلب'),
              ),
            ),
          SizedBox(
            height: 50,
            child: FilledButton(
              onPressed: submitting
                  ? null
                  : () => _attemptSubmit(delivery, address, products),
              child: submitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('تأكيد الطلب'),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'سيتم تسجيل الطلب على خادم BMP، ويظل قيد المراجعة حتى اعتماده.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              color: Colors.black54,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _attemptSubmit(
    bool delivery,
    dynamic address,
    List<Product> products,
  ) async {
    if (widget.cart.items.isEmpty) {
      _message('السلة فارغة.');
      return;
    }

    if (delivery && address == null) {
      _message('أضف عنوان التوصيل واختره أولًا.');
      return;
    }

    if (products.any((p) => p.requiresPrescription)) {
      _message(
        'توجد منتجات تتطلب وصفة طبية. أرسل صورة الروشتة من تبويب الروشتة ليراجعها الصيدلي.',
      );
      return;
    }

    if (supabase.auth.currentSession == null) {
      _message('سجّل الدخول أولًا قبل إنشاء الطلب.');
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => OtpLoginScreen(session: widget.session),
        ),
      );
      if (mounted) setState(() {});
      return;
    }

    final customerName = customerNameController.text.trim();
    final customerPhone = customerPhoneController.text.trim();

    if (customerName.length < 3) {
      _message('اكتب اسم العميل بالكامل.');
      return;
    }

    if (customerPhone.replaceAll(RegExp(r'[^0-9]'), '').length < 10) {
      _message('اكتب رقم موبايل صحيح للعميل.');
      return;
    }

    setState(() => submitting = true);

    try {
      final branches = await branchesFuture;
      final chosen = _findChosenBranch(branches);

      if (chosen == null || chosen['id'] == null) {
        throw Exception(
          'تعذر تحديد الفرع المختار. تأكد من اختيار خسرو أو حيدر.',
        );
      }

      final notes = notesController.text.trim();

      await CustomerIdentityService().save(
        fullName: customerName,
        phone: customerPhone,
      );

      final result = await OrderService().createOrder(
        branchId: chosen['id'].toString(),
        fulfillmentType: delivery ? 'delivery' : 'pickup',
        paymentMethod:
            widget.app.payment == 'دفع إلكتروني' ? 'electronic' : 'cash',
        deliveryAddress: delivery ? address.fullAddress.toString() : null,
        customerNotes: notes.isEmpty ? null : notes,
        items: {
          for (final product in products)
            product: widget.cart.items[product.id] ?? 0,
        },
      );

      if (!mounted) return;

      final orderNumber = (result['order_number'] ??
              result['orderNumber'] ??
              result['id'] ??
              '')
          .toString();

      final quantities = {
        for (final product in products)
          product.id: widget.cart.items[product.id] ?? 0,
      };
      final orderTotal = products.fold<double>(
        0,
        (sum, product) => sum + product.price * (quantities[product.id] ?? 0),
      );

      final orderMessage = _branchOrderMessage(
        orderNumber: orderNumber,
        customerName: customerName,
        customerPhone: customerPhone,
        branch: widget.app.selectedBranch,
        delivery: delivery,
        address: delivery ? address.fullAddress.toString() : null,
        products: products,
        quantities: quantities,
        total: orderTotal,
        notes: notes,
      );

      widget.cart.clear();

      // WhatsApp only opens a draft: the branch sees the order for real
      // through the app, and the customer is asked to press send.
      var whatsappOpened =
          await bmpOpenWhatsApp(widget.app.selectedBranch, orderMessage);

      if (!mounted) return;

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            Future<void> openWhatsApp() async {
              final opened = await bmpOpenWhatsApp(
                widget.app.selectedBranch,
                orderMessage,
              );
              if (dialogContext.mounted) {
                setDialogState(() => whatsappOpened = opened);
              }
            }

            return AlertDialog(
              icon: const Icon(
                Icons.check_circle_rounded,
                color: Color(0xFF28764A),
                size: 46,
              ),
              title: const Text('تم تسجيل طلبك'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      orderNumber.isEmpty
                          ? 'تم تسجيل الطلب، والخادم لم يرجع رقمًا له.'
                          : 'رقم الطلب: $orderNumber',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        height: 1.6,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      whatsappOpened
                          ? 'افتح واتساب فرع ${widget.app.selectedBranch} واضغط إرسال على الرسالة الجاهزة، عشان الفرع يشوف الطلب فورًا.'
                          : 'مقدرناش نفتح واتساب. الطلب محفوظ ومسجل، والفرع بيشوفه في التطبيق.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        height: 1.6,
                        fontWeight: FontWeight.w700,
                        color: whatsappOpened
                            ? const Color(0xFF28764A)
                            : const Color(0xFF9E3B3B),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'الفرع بيشوف الطلب في التطبيق كمان، مش بس على واتساب.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.black54,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'سيقوم صيدلي فرع ${widget.app.selectedBranch} بمراجعة الطلب وتأكيده.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 12, height: 1.5),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: openWhatsApp,
                  child: const Text('فتح واتساب الفرع'),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    Navigator.pop(context);
                  },
                  child: const Text('العودة للمتجر'),
                ),
                FilledButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(builder: (_) => const OrdersScreen()),
                    );
                  },
                  child: const Text('متابعة طلباتي'),
                ),
              ],
            );
          },
        ),
      );
    } catch (e) {
      if (!mounted) return;
      _message('تعذر إنشاء الطلب: $e');
    } finally {
      if (mounted) {
        setState(() => submitting = false);
      }
    }
  }

  String _branchOrderMessage({
    required String orderNumber,
    required String customerName,
    required String customerPhone,
    required String branch,
    required bool delivery,
    required String? address,
    required List<Product> products,
    required Map<String, int> quantities,
    required double total,
    required String notes,
  }) {
    final lines = <String>[
      'طلب جديد من تطبيق BMP',
      if (orderNumber.isNotEmpty) 'رقم الطلب: $orderNumber',
      'الفرع: $branch',
      'العميل: $customerName',
      'الموبايل: $customerPhone',
      delivery ? 'الاستلام: توصيل للمنزل' : 'الاستلام: من الفرع',
      if (delivery && (address ?? '').isNotEmpty) 'العنوان: $address',
      'المنتجات:',
    ];

    for (final product in products) {
      final quantity = quantities[product.id] ?? 0;
      lines.add(
        '- $quantity × ${product.name} = '
        '${(product.price * quantity).toStringAsFixed(2)} ج.م',
      );
    }

    lines.add('الإجمالي المبدئي: ${total.toStringAsFixed(2)} ج.م');
    if (notes.isNotEmpty) lines.add('ملاحظات: $notes');

    return lines.join('\n');
  }

  void _message(String value) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  Widget _sectionTitle(String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Text(
        value,
        style: const TextStyle(
          fontWeight: FontWeight.w900,
          color: Color(0xFF10213D),
          fontSize: 16,
        ),
      ),
    );
  }

  Widget _priceLine(
    String label,
    double amount, {
    bool bold = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(fontWeight: bold ? FontWeight.w900 : FontWeight.normal),
        ),
        Text(
          '${amount.toStringAsFixed(2)} ج.م',
          style: TextStyle(
            fontWeight: bold ? FontWeight.w900 : FontWeight.w600,
            color: const Color(0xFF10213D),
          ),
        ),
      ],
    );
  }
}
