import 'package:bmp_customer_app/models/product.dart';
import 'package:bmp_customer_app/widgets/product_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows a fallback for a product without a name', (tester) async {
    final product = Product.fromJson({'id': 'unnamed', 'price': 0});

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProductCard(product: product, onAdd: () {}),
        ),
      ),
    );

    expect(find.text('منتج بدون اسم'), findsOneWidget);
  });
}
