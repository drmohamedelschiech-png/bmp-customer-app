
import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../state/cart_state.dart';
import '../state/address_state.dart';
import '../state/customer_session_state.dart';
import 'addresses_screen.dart';
import 'checkout_review_screen.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({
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
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: cart,
        builder: (context, _) {
          final selected = cart.selectedProducts;

          return ListView(
            padding: const EdgeInsets.all(18),
            children: [
              const Text(
                'سلة التسوق',
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF10213D),
                ),
              ),

              const SizedBox(height: 14),

              if (selected.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 80),
                  child: Column(
                    children: [
                      Icon(
                        Icons.shopping_bag_outlined,
                        size: 55,
                        color: Color(0xFFC6A15B),
                      ),
                      SizedBox(height: 12),
                      Text('السلة فارغة'),
                      Text(
                        'أضف المنتجات التي تحتاجها من المتجر',
                        style: TextStyle(color: Colors.black54),
                      ),
                    ],
                  ),
                ),

              for (final p in selected)
                Card(
                  child: ListTile(
                    title: Text(
                      p.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Text(
                      '${p.price.toStringAsFixed(2)} ج.م',
                    ),
                    leading: const CircleAvatar(
                      backgroundColor: Color(0xFFF4F0E8),
                      child: Icon(
                        Icons.medication_outlined,
                        color: Color(0xFF9A793B),
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          onPressed: () => cart.decrement(p),
                          icon: const Icon(
                            Icons.remove_circle_outline,
                          ),
                        ),
                        Text(
                          '${cart.items[p.id]}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        IconButton(
                          onPressed: () => cart.add(p),
                          icon: const Icon(
                            Icons.add_circle_outline,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              if (selected.isNotEmpty) ...[
                const SizedBox(height: 12),

                _selector(
                  'طريقة الاستلام',
                  app.fulfillment,
                  ['توصيل للمنزل', 'استلام من الفرع'],
                  app.setFulfillment,
                ),

                const SizedBox(height: 10),

                _selector(
                  'الفرع',
                  app.selectedBranch,
                  ['خسرو', 'حيدر'],
                  app.setBranch,
                ),

                if (app.fulfillment == 'توصيل للمنزل') ...[
                  const SizedBox(height: 10),

                  AnimatedBuilder(
                    animation: addresses,
                    builder: (_, __) {
                      final address = addresses.selected;

                      return Card(
                        child: ListTile(
                          leading: const Icon(
                            Icons.location_on_outlined,
                            color: Color(0xFFC6A15B),
                          ),
                          title: Text(
                            address == null
                                ? 'اختر عنوان التوصيل'
                                : '${address.label} — ${address.recipient}',
                          ),
                          subtitle: Text(
                            address?.fullAddress ??
                                'أضف عنوانًا من حسابك أولًا',
                          ),
                          trailing: const Icon(Icons.chevron_left),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => AddressesScreen(
                                state: addresses,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],

                const SizedBox(height: 10),

                const Card(
                  child: ListTile(
                    leading: const Icon(
                      Icons.payments_outlined,
                      color: Color(0xFFC6A15B),
                    ),
                    title: const Text('طريقة الدفع'),
                    subtitle: const Text(
                      'نقدي عند الاستلام. الدفع الإلكتروني هيتاح قريبًا.',
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        _line(
                          'الإجمالي المبدئي',
                          '${cart.subtotal.toStringAsFixed(2)} ج.م',
                          bold: true,
                        ),

                        const SizedBox(height: 14),

                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: () {
                              if (cart.items.isEmpty) return;

                              if (app.fulfillment ==
                                      'توصيل للمنزل' &&
                                  addresses.selected == null) {
                                ScaffoldMessenger.of(context)
                                    .showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'اختر عنوان التوصيل أولًا.',
                                    ),
                                  ),
                                );
                                return;
                              }

                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      CheckoutReviewScreen(
                                    cart: cart,
                                    app: app,
                                    addresses: addresses,
                                    session: session,
                                  ),
                                ),
                              );
                            },
                            child: const Text(
                              'متابعة إتمام الطلب',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const Text(
                  'سيتم إرسال طلبك إلى خادم BMP بعد تأكيده، '
                  'ويظل قيد المراجعة حتى اعتماده.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.black54,
                  ),
                ),
              ],
            ],
          );
        },
      );

  Widget _selector(
    String title,
    String value,
    List<String> options,
    ValueChanged<String> onChanged,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 4,
        ),
        child: DropdownButtonFormField<String>(
          value: value,
          decoration: InputDecoration(
            labelText: title,
            border: InputBorder.none,
          ),
          items: options
              .map(
                (v) => DropdownMenuItem(
                  value: v,
                  child: Text(v),
                ),
              )
              .toList(),
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ),
    );
  }

  Widget _line(
    String label,
    String value, {
    bool bold = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontWeight:
                bold ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontWeight:
                bold ? FontWeight.w900 : FontWeight.normal,
            color: const Color(0xFF10213D),
          ),
        ),
      ],
    );
  }
}
