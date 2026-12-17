import 'package:flutter/material.dart';
import '../models/product.dart';

class ProductCard extends StatelessWidget {
  const ProductCard({super.key, required this.product, required this.onAdd});
  final Product product;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          height: 92, width: double.infinity,
          decoration: BoxDecoration(color: const Color(0xFFF4F0E8), borderRadius: BorderRadius.circular(13)),
          child: const Icon(Icons.medication_outlined, size: 42, color: Color(0xFFC6A15B)),
        ),
        const SizedBox(height: 9),
        Text(product.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF10213D))),
        const SizedBox(height: 4),
        Text(product.category, style: const TextStyle(fontSize: 11, color: Colors.black54)),
        const Spacer(),
        Row(children: [
          Expanded(child: Text('${product.price.toStringAsFixed(0)} ج.م', style: const TextStyle(fontWeight: FontWeight.w800))),
          IconButton.filledTonal(onPressed: onAdd, icon: const Icon(Icons.add, size: 19), visualDensity: VisualDensity.compact),
        ]),
      ]),
    ),
  );
}
